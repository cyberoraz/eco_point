import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/qr/material_type.dart';
import '../models/collection_record.dart';
import '../models/collector_profile.dart';
import '../models/material_rate.dart';

/// Hive box isimleri.
abstract final class BoxNames {
  static const collectorProfiles = 'ecocollect_collector_profiles';
  static const records = 'ecocollect_records';
  static const rates = 'ecocollect_rates';
  static const meta = 'ecocollect_meta';
}

/// Hive local veri kaynağı: kutuları açar, adapter'ları kaydeder,
/// varsayılan puan oranlarını seed eder.
class LocalDataSource {
  Future<void> init() async {
    await Hive.initFlutter();
    await openAll();
  }

  /// Testlerde path_provider olmadan Hive'ı temp dizinde açar.
  Future<void> initForTest(String directoryPath) async {
    Hive.init(directoryPath);
    await openAll();
  }

  bool _adaptersRegistered = false;

  Future<void> openAll() async {
    if (!_adaptersRegistered) {
      Hive.registerAdapter(CollectorProfileAdapter());
      Hive.registerAdapter(CollectionRecordAdapter());
      Hive.registerAdapter(MaterialRateAdapter());
      _adaptersRegistered = true;
    }

    await Hive.openBox<CollectorProfile>(BoxNames.collectorProfiles);
    await Hive.openBox<CollectionRecord>(BoxNames.records);
    await Hive.openBox<MaterialRate>(BoxNames.rates);
    await Hive.openBox<dynamic>(BoxNames.meta);

    await seedRatesOnce();
  }

  Future<void> seedRatesOnce() async {
    final rates = Hive.box<MaterialRate>(BoxNames.rates);
    final meta = Hive.box<dynamic>(BoxNames.meta);
    // Eksik türler (ör. eski sürümden kalan yedeklerde) her zaman tamamlanır;
    // aksi halde pointsPerKgOf ilgili tür için StateError fırlatır.
    for (final m in MaterialType.values) {
      if (rates.get(m.id) == null) {
        await rates.put(
          m.id,
          MaterialRate(
            materialType: m,
            pointsPerKg: AppConstants.defaultRatesPerKg[m.id] ?? 50,
            isActive: true,
          ),
        );
      }
    }
    await meta.put('rates_seeded_v1', true);
  }

  // Accessors ----------------------------------------------------------------

  Box<CollectorProfile> collectorProfiles() =>
      Hive.box<CollectorProfile>(BoxNames.collectorProfiles);
  Box<CollectionRecord> records() =>
      Hive.box<CollectionRecord>(BoxNames.records);
  Box<MaterialRate> rateBox() => Hive.box<MaterialRate>(BoxNames.rates);
  Box<dynamic> metaBox() => Hive.box<dynamic>(BoxNames.meta);

  /// Tüm yerel veriyi sıfırlar (onay sonrası çağrılır).
  Future<void> resetAll() async {
    await collectorProfiles().clear();
    await records().clear();
    await rateBox().clear();
    await metaBox().clear();
    await seedRatesOnce();
  }
}
