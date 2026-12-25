import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../datasources/local_data_source.dart';
import '../models/material_rate.dart';

/// Puan oranları tek bir merkezi yapılandırmadan yönetilir.
/// Değişiklikler yalnızca İLERİYE DÖNÜK uygulanır; eski teslimat
/// kayıtlarının puanları geriye dönük değiştirilmez.
class RatesRepository {
  RatesRepository(this._bus);

  final DataChangeBus _bus;
  LocalDataSource get _ds => sl<LocalDataSource>();

  List<MaterialRate> all() {
    final list = _ds.rateBox().values.toList()
      ..sort(
        (a, b) => a.materialType.index.compareTo(b.materialType.index),
      );
    return list;
  }

  MaterialRate? get(MaterialType type) => _ds.rateBox().get(type.id);

  /// Rate'i tam sayı tablo gösterimi için kolay erişim.
  double pointsPerKgOf(MaterialType type) {
    final rate = _ds.rateBox().get(type.id);
    if (rate == null) {
      throw StateError('Rate bulunamadı: ${type.id}');
    }
    return rate.pointsPerKg;
  }

  bool isActiveOf(MaterialType type) =>
      _ds.rateBox().get(type.id)?.isActive ?? true;

  /// "Puan oranları değiştirildiğinde eski teslimat kayıtlarının
  /// puanlarını geriye dönük değiştirme" kuralına uygun olarak
  /// kayıtlara DOKUNMAZ, yalnızca oranları günceller.
  Future<void> updatePointsPerKg(MaterialType type, double pointsPerKg) async {
    if (!pointsPerKg.isFinite || pointsPerKg <= 0 || pointsPerKg > 100000) {
      throw ArgumentError.value(
        pointsPerKg,
        'pointsPerKg',
        'Puan oranı 0\'dan büyük ve geçerli bir sayı olmalı.',
      );
    }
    final rate = _ds.rateBox().get(type.id);
    if (rate == null) {
      throw StateError('Rate bulunamadı: ${type.id}');
    }
    rate.pointsPerKg = pointsPerKg;
    await _ds.rateBox().put(type.id, rate);
    _bus.notify(DataChangeType.rates);
  }

  Future<void> setActive(MaterialType type, bool isActive) async {
    final rate = _ds.rateBox().get(type.id);
    if (rate == null) {
      return;
    }
    rate.isActive = isActive;
    await _ds.rateBox().put(type.id, rate);
    _bus.notify(DataChangeType.rates);
  }

  Future<void> resetToDefaults() async {
    await _ds.rateBox().clear();
    await _ds.seedRatesOnce();
    _bus.notify(DataChangeType.rates);
  }

  /// Aktif atık türleri (seçim ekranı için).
  List<MaterialType> activeMaterials() => MaterialType.values
      .where((m) => isActiveOf(m))
      .toList(growable: false);
}
