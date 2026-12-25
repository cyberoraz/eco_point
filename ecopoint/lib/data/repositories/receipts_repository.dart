import 'dart:collection';

import '../../core/qr/material_type.dart';
import '../datasources/local_data_source.dart';
import '../models/collection_receipt.dart';

/// İçe aktarılan teslimat belgeleri.
///
/// Tekilleştirme: [putIfAbsent] transactionId anahtarıyla atomik ekleme
/// yapar; aynı işlem QR kodu ikinci kez okunduğunda tekrar eklenmez.
class ReceiptsRepository {
  ReceiptsRepository(this._ds);
  final LocalDataSource _ds;

  List<CollectionReceipt> all() {
    final list = _ds.receipts().values.toList();
    list.sort((a, b) => b.importedAt.compareTo(a.importedAt));
    return UnmodifiableListView(list);
  }

  bool contains(String transactionId) =>
      _ds.receipts().containsKey(transactionId);

  /// Geri döndürdüğü değer: işlem gerçekten yeni eklenmiş mi?
  Future<bool> putIfAbsent(CollectionReceipt receipt) async {
    final box = _ds.receipts();
    if (box.containsKey(receipt.transactionId)) {
      return false;
    }
    await box.put(receipt.transactionId, receipt);
    return true;
  }

  /// Başarısız içe aktarmada eklenen kaydı geri alır.
  Future<void> remove(String transactionId) async {
    await _ds.receipts().delete(transactionId);
  }

  List<CollectionReceipt> byStudent(String studentId) =>
      all().where((r) => r.studentId == studentId).toList();

  /// Tüm teslimatların toplam kilogramı.
  int totalWeightGrams([String? studentId]) => all()
      .where((r) => studentId == null || r.studentId == studentId)
      .fold(0, (sum, r) => sum + r.weightGrams);

  /// Atık türüne göre toplam kilogram.
  Map<MaterialType, int> weightByMaterial() {
    final result = <MaterialType, int>{};
    for (final m in MaterialType.values) {
      result[m] = 0;
    }
    for (final r in all()) {
      final items = r.items;
      if (items != null && items.isNotEmpty) {
        for (final item in items) {
          result[item.materialType] =
              (result[item.materialType] ?? 0) + item.weightGrams;
        }
      } else {
        result[r.materialType] = (result[r.materialType] ?? 0) + r.weightGrams;
      }
    }
    return result;
  }
}
