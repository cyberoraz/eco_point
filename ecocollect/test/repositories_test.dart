import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'package:ecocollect/core/qr/material_type.dart';
import 'package:ecocollect/core/qr/qr_payload.dart';
import 'package:ecocollect/core/utils/formatters.dart';
import 'package:ecocollect/data/datasources/local_data_source.dart';
import 'package:ecocollect/data/models/collection_record.dart';
import 'package:ecocollect/data/repositories/backup_repository.dart';
import 'package:ecocollect/data/repositories/collection_repository.dart';
import 'package:ecocollect/data/repositories/rates_repository.dart';
import 'package:ecocollect/domain/usecases/create_collection_usecase.dart';
import 'package:ecocollect/domain/usecases/reports_service.dart';
import 'package:ecocollect/core/data/data_change_bus.dart';

final sl = GetIt.instance;

/// Test DI kayıtları.
Future<void> registerTestDependencies() async {
  if (sl.isRegistered<LocalDataSource>()) {
    return;
  }
  final dir = await Directory.systemTemp.createTemp('ecocollect_test');
  final ds = LocalDataSource();
  await ds.initForTest(dir.path);
  sl.registerSingleton<LocalDataSource>(ds);
  sl.registerSingleton<DataChangeBus>(DataChangeBus());
  sl.registerSingleton<CollectionRepository>(CollectionRepository(ds));
  sl.registerSingleton<RatesRepository>(RatesRepository(sl<DataChangeBus>()));
  sl.registerSingleton<BackupRepository>(BackupRepository(ds));
  sl.registerSingleton<CreateCollectionUseCase>(CreateCollectionUseCase());
}

CollectionRecord recordAt(
  String txId,
  DateTime at, {
  MaterialType material = MaterialType.plastic,
  int weightGrams = 2600,
  int points = 260,
  String student = 'Elif Yılmaz',
}) {
  return CollectionRecord(
    transactionId: txId,
    studentId: 'student-$txId',
    studentName: student,
    className: '5-A',
    materialType: material,
    weightGrams: weightGrams,
    points: points,
    collectorId: 'collector-1',
    createdAt: at,
  );
}

void main() {
  setUpAll(registerTestDependencies);

  setUp(() async {
    await sl<LocalDataSource>().records().clear();
    await sl<LocalDataSource>().rateBox().clear();
    await sl<LocalDataSource>().metaBox().clear();
    await sl<LocalDataSource>().seedRatesOnce();
  });

  group('LocalDataSource — kalıcılık ve seed', () {
    test('Teslimat kaydı Hive kutusunda saklanır ve geri okunur', () async {
      final at = DateTime.utc(2026, 10, 23, 12);
      final r = recordAt('tx-persist-1', at);
      await sl<LocalDataSource>().records().put(r.transactionId, r);

      final loaded = sl<LocalDataSource>().records().get('tx-persist-1');
      expect(loaded, isNotNull);
      expect(loaded?.points, 260);
      expect(loaded?.weightGrams, 2600);
      expect(loaded?.materialType, MaterialType.plastic);
    });

    test('Varsayılan puan oranları seed edilir', () {
      final rates = sl<LocalDataSource>().rateBox();
      expect(rates.length, MaterialType.values.length);
      expect(rates.get('plastic')?.pointsPerKg, 100);
      expect(rates.get('paper')?.pointsPerKg, 80);
      expect(rates.get('cardboard')?.pointsPerKg, 60);
      expect(rates.get('metal')?.pointsPerKg, 120);
      expect(rates.get('glass')?.pointsPerKg, 50);
    });

    test('resetAll tüm kutuları temizler ve oranları yeniden seed eder',
        () async {
      await sl<CollectionRepository>().add(
        transactionId: 'tx-reset',
        studentId: 's',
        studentName: 'N',
        className: 'A',
        materialType: MaterialType.plastic,
        weightGrams: 100,
        points: 10,
        collectorId: 'c',
        createdAt: DateTime.now(),
      );
      await sl<LocalDataSource>().resetAll();
      expect(sl<LocalDataSource>().records().isEmpty, isTrue);
      expect(sl<LocalDataSource>().rateBox().get('plastic')?.pointsPerKg, 100);
    });
  });

  group('CollectionRepository — UUID anahtar kimliği', () {
    test('newTransactionId benzersiz UUID üretir', () {
      final repo = sl<CollectionRepository>();
      final a = repo.newTransactionId();
      final b = repo.newTransactionId();
      expect(a, isNot(b));
      expect(a.length >= 32, isTrue);
    });

    test('contains transactionId kimliğine göre doğrulanır', () async {
      final repo = sl<CollectionRepository>();
      await repo.add(
        transactionId: 'tx-contains',
        studentId: 's',
        studentName: 'N',
        className: 'A',
        materialType: MaterialType.paper,
        weightGrams: 500,
        points: 40,
        collectorId: 'c',
        createdAt: DateTime.now(),
      );
      expect(repo.contains('tx-contains'), isTrue);
      expect(repo.contains('tx-unknown'), isFalse);
    });
  });

  group('RatesRepository — merkezi puan oranları', () {
    test('updatePointsPerKg yalnızca ileriye dönük etki eder', () async {
      final repo = sl<RatesRepository>();
      // Eski kayıt 100 puanlık oranla yazılıyor.
      await sl<CollectionRepository>().add(
        transactionId: 'tx-retro',
        studentId: 's',
        studentName: 'N',
        className: 'A',
        materialType: MaterialType.plastic,
        weightGrams: 2600,
        points: 260,
        collectorId: 'c',
        createdAt: DateTime.now(),
      );

      // Oranı 50'ye düşür.
      await repo.updatePointsPerKg(MaterialType.plastic, 50);

      // Oran değişti ama geçmiş kaydın puanı aynen kalır.
      expect(repo.pointsPerKgOf(MaterialType.plastic), 50);
      expect(
        sl<LocalDataSource>().records().get('tx-retro')?.points,
        260,
      );
    });

    test('setActive malzemeyi seçim listesinden çıkarır', () async {
      final repo = sl<RatesRepository>();
      expect(repo.activeMaterials(), contains(MaterialType.glass));
      await repo.setActive(MaterialType.glass, false);
      expect(repo.activeMaterials(), isNot(contains(MaterialType.glass)));
      await repo.setActive(MaterialType.glass, true);
    });

    test('resetToDefaults varsayılanları geri koyar', () async {
      final repo = sl<RatesRepository>();
      await repo.updatePointsPerKg(MaterialType.metal, 999);
      await repo.resetToDefaults();
      expect(repo.pointsPerKgOf(MaterialType.metal), 120);
    });
  });

  group('CreateCollectionUseCase — tartım kuralları', () {
    test('2600 g plastik → 260 puan; kayıt ÖNCE yazılır', () async {
      final outcome = await sl<CreateCollectionUseCase>().execute(
        student: StudentQrPayload(
          version: 1,
          studentId: 'student-uuid-1',
          name: 'Elif Yılmaz',
          className: '5-A',
        ),
        materialType: MaterialType.plastic,
        weightKgText: '2,6',
        collectorId: 'collector-1',
      );
      expect(outcome.success, isTrue);
      expect(outcome.points, 260);
      expect(outcome.payload?.points, 260);
      expect(outcome.payload?.transactionId, isNotEmpty);

      // Kayıt Hive'a yazılmış olmalı.
      expect(
        sl<CollectionRepository>()
            .contains(outcome.payload!.transactionId),
        isTrue,
      );
    });

    test('Ağırlık sınır altında reddedilir (10 g altı)', () async {
      final outcome = await sl<CreateCollectionUseCase>().execute(
        student: StudentQrPayload(
          version: 1, studentId: 's', name: 'N', className: 'A',
        ),
        materialType: MaterialType.plastic,
        weightKgText: '0,009',
        collectorId: 'collector-1',
      );
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'weight_too_low');
    });

    test('Ağırlık sınır üstünde reddedilir (100 kg üstü)', () async {
      final outcome = await sl<CreateCollectionUseCase>().execute(
        student: StudentQrPayload(
          version: 1, studentId: 's', name: 'N', className: 'A',
        ),
        materialType: MaterialType.plastic,
        weightKgText: '150',
        collectorId: 'collector-1',
      );
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'weight_too_high');
    });

    test('Geçersiz ağırlık metni reddedilir', () async {
      final outcome = await sl<CreateCollectionUseCase>().execute(
        student: StudentQrPayload(
          version: 1, studentId: 's', name: 'N', className: 'A',
        ),
        materialType: MaterialType.plastic,
        weightKgText: 'abc',
        collectorId: 'collector-1',
      );
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'invalid_weight');
    });

    test('Devre dışı malzeme reddedilir', () async {
      await sl<RatesRepository>().setActive(MaterialType.paper, false);
      final outcome = await sl<CreateCollectionUseCase>().execute(
        student: StudentQrPayload(
          version: 1, studentId: 's', name: 'N', className: 'A',
        ),
        materialType: MaterialType.paper,
        weightKgText: '1',
        collectorId: 'collector-1',
      );
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'material_inactive');
      await sl<RatesRepository>().setActive(MaterialType.paper, true);
    });

    test('parseKgToGrams virgül ve nokta ondalığı kabul eder', () {
      expect(CreateCollectionUseCase.parseKgToGrams('2,6'), 2600);
      expect(CreateCollectionUseCase.parseKgToGrams('2.6'), 2600);
      expect(CreateCollectionUseCase.parseKgToGrams('0,5'), 500);
      expect(CreateCollectionUseCase.parseKgToGrams(''), isNull);
      expect(CreateCollectionUseCase.parseKgToGrams('xyz'), isNull);
      expect(CreateCollectionUseCase.parseKgToGrams('-1'), isNull);
    });
  });

  group('BackupRepository — JSON dışa/içe aktarım', () {
    test('exportAsString + importFromString yuvarlanır (roundtrip)', () async {
      await sl<CollectionRepository>().add(
        transactionId: 'tx-backup-1',
        studentId: 's-1',
        studentName: 'Metin Çetin',
        className: '6-B',
        materialType: MaterialType.metal,
        weightGrams: 1200,
        points: 144,
        collectorId: 'collector-1',
        createdAt: DateTime.utc(2026, 10, 20, 9),
      );

      final backup = sl<BackupRepository>().exportAsString();

      // Şu an kayıt'.
      await sl<LocalDataSource>().records().clear();
      expect(sl<LocalDataSource>().records().isEmpty, isTrue);

      final imported = await sl<BackupRepository>().importFromString(backup);
      expect(imported, 1);

      final restored = sl<LocalDataSource>().records().get('tx-backup-1');
      expect(restored?.studentName, 'Metin Çetin');
      expect(restored?.materialType, MaterialType.metal);
      expect(restored?.weightGrams, 1200);
      expect(restored?.points, 144);
    });

    test('Bozuk JSON reddedilir', () async {
      expect(
        () => sl<BackupRepository>().importFromString('not-json{{'),
        throwsA(isA<FormatException>()),
      );
    });

    test('Şema sürümü bilinmiyorsa reddedilir', () {
      expect(
        () => sl<BackupRepository>()
            .importFromString('{"schemaVersion":99,"records":[]}'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('ReportsService — haftalık özet ve dağılım', () {
    test('Hafta günlerinde özet(kari) günler doğru hesaplanır', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final records = <CollectionRecord>[];
      for (final i in [0, 0, 1]) {
        records.add(
          recordAt(
            'tx-report-$i-$i',
            today.subtract(Duration(days: i)),
            weightGrams: 1000 * (i + 1),
          ),
        );
      }
      final week = ReportsService.currentWeek(records);
      expect(week.length, 7);
      // Today haftanın 6. günü ise (Salı vb.) indekse göre doğrula.
      final todayIndex = DateTime.now().weekday - 1;
      // Bugün için 2 kayıt × 1000 g.
      expect(week[todayIndex].weightGrams, 2000);
    });

    test('distributionByMaterial toplamı tür bazında gruplar', () {
      final now = DateTime.now();
      final records = [
        recordAt('a', now, material: MaterialType.plastic, weightGrams: 1000),
        recordAt('b', now, material: MaterialType.plastic, weightGrams: 500),
        recordAt('c', now, material: MaterialType.glass, weightGrams: 700),
      ];
      final dist = ReportsService.distributionByMaterial(records);
      expect(dist[MaterialType.plastic], 1500);
      expect(dist[MaterialType.glass], 700);
      expect(dist[MaterialType.metal], 0);
    });

    test('carbonEstimateKg katsayılarla hesaplanır', () {
      final now = DateTime.now();
      final records = [
        recordAt('c1', now, material: MaterialType.plastic, weightGrams: 1000),
      ];
      // Plastik katsayısı 1.5 kg CO2/kg.
      expect(ReportsService.carbonEstimateKg(records), closeTo(1.5, 0.001));
    });
  });

  group('Formatters', () {
    test('2600 gram → "2,6 kg"', () {
      expect(Formatters.weight(2600), '2,6 kg');
    });
    test('puan binlik ayraçlı', () {
      expect(Formatters.point(2600), contains('.'));
    });
  });
}
