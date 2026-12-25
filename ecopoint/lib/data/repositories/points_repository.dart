import 'dart:collection';

import 'package:uuid/uuid.dart';

import '../datasources/local_data_source.dart';
import '../models/point_transaction.dart';

/// Puan bakiyesi tek başına saklanmaz; hareketlerden türetilir.
/// Böylece kayıt olmayan (rollback edilen) işlemler bakiyeyi bozamaz.
class PointsRepository {
  PointsRepository(this._ds);
  final LocalDataSource _ds;

  List<PointTransaction> all() {
    final list = _ds.pointTransactions().values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return UnmodifiableListView(list);
  }

  /// Tekilleştirme kontrolü: aynı kaynak işlemle iki hareket oluşmasın.
  bool containsSource(String sourceTransactionId) =>
      all().any((t) => t.sourceTransactionId == sourceTransactionId);

  Future<PointTransaction> add({
    required PointTxType type,
    required int points,
    required String description,
    String? sourceTransactionId,
  }) async {
    if (points <= 0) {
      throw ArgumentError.value(
        points,
        'points',
        'Puan hareketi pozitif olmalı.',
      );
    }
    final tx = PointTransaction(
      id: const Uuid().v4(),
      sourceTransactionId: sourceTransactionId,
      type: type,
      points: points,
      description: description,
      createdAt: DateTime.now(),
    );
    await _ds.pointTransactions().put(tx.id, tx);
    return tx;
  }

  /// Mevcut bakiye: earn toplamı − spend toplamı.
  int balance() => all().fold(
    0,
    (sum, t) => t.type == PointTxType.earn ? sum + t.points : sum - t.points,
  );

  List<PointTransaction> bySource(String sourceTransactionId) =>
      all().where((t) => t.sourceTransactionId == sourceTransactionId).toList();

  /// Başarısız/geri alınan işlemlerde hareketi kaldırır.
  Future<void> remove(String id) async {
    await _ds.pointTransactions().delete(id);
  }
}
