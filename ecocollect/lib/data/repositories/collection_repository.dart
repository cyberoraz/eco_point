import 'package:uuid/uuid.dart';

import '../../core/qr/material_type.dart';
import '../datasources/local_data_source.dart';
import '../models/collection_record.dart';

/// Teslimat kayıtları — transactionId anahtarıyla tekilleştirilir.
class CollectionRepository {
  CollectionRepository(this._ds);
  final LocalDataSource _ds;

  List<CollectionRecord> all() {
    final list = _ds.records().values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Yeni kayıt; benzersiz UUID üretir ve döndürür.
  /// Aynı transactionId ile tekrar çağrılmaz (Yeni Teslimat butonuna
  /// her basış yeni UUID üretir).
  Future<CollectionRecord> add({
    required String transactionId,
    required String studentId,
    required String studentName,
    required String className,
    required MaterialType materialType,
    required int weightGrams,
    required int points,
    required String collectorId,
    required DateTime createdAt,
  }) async {
    final record = CollectionRecord(
      transactionId: transactionId,
      studentId: studentId,
      studentName: studentName,
      className: className,
      materialType: materialType,
      weightGrams: weightGrams,
      points: points,
      collectorId: collectorId,
      createdAt: createdAt,
    );
    await _ds.records().put(record.transactionId, record);
    return record;
  }

  bool contains(String transactionId) =>
      _ds.records().containsKey(transactionId);

  /// Teslimat ID üreten yardımcı.
  String newTransactionId() => const Uuid().v4();
}
