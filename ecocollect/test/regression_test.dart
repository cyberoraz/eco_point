import 'dart:io';

import 'package:ecocollect/core/data/data_change_bus.dart';
import 'package:ecocollect/core/qr/material_type.dart';
import 'package:ecocollect/core/qr/qr_payload.dart';
import 'package:ecocollect/data/datasources/local_data_source.dart';
import 'package:ecocollect/data/repositories/backup_repository.dart';
import 'package:ecocollect/data/repositories/collection_repository.dart';
import 'package:ecocollect/data/repositories/collector_profile_repository.dart';
import 'package:ecocollect/data/repositories/rates_repository.dart';
import 'package:ecocollect/domain/usecases/create_collection_usecase.dart';
import 'package:ecocollect/presentation/collect/weighing_cubit.dart';
import 'package:ecocollect/presentation/history/history_cubit.dart';
import 'package:ecocollect/presentation/home/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

final _student = StudentQrPayload(
  version: 1,
  studentId: 'student-1',
  name: 'Ece Yılmaz',
  className: '5-A',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final dir = await Directory.systemTemp.createTemp('ecocollect_regression');
    final ds = LocalDataSource();
    await ds.initForTest(dir.path);
    sl.registerSingleton<LocalDataSource>(ds);
    final bus = DataChangeBus();
    sl.registerSingleton<DataChangeBus>(bus);
    sl.registerSingleton<CollectionRepository>(CollectionRepository(ds));
    sl.registerSingleton<CollectorProfileRepository>(
      CollectorProfileRepository(ds),
    );
    sl.registerSingleton<RatesRepository>(RatesRepository(bus));
    sl.registerSingleton<BackupRepository>(BackupRepository(ds));
    sl.registerSingleton<CreateCollectionUseCase>(CreateCollectionUseCase());
  });

  setUp(() async {
    final ds = sl<LocalDataSource>();
    await ds.records().clear();
    await ds.rateBox().clear();
    await ds.metaBox().clear();
    await ds.collectorProfiles().clear();
    await ds.seedRatesOnce();
  });

  group('Regresyon — ağırlık ayrıştırma', () {
    test('Infinity/NaN ve taşan değerler reddedilir', () {
      expect(CreateCollectionUseCase.parseKgToGrams('Infinity'), isNull);
      expect(CreateCollectionUseCase.parseKgToGrams('-Infinity'), isNull);
      expect(CreateCollectionUseCase.parseKgToGrams('NaN'), isNull);
      expect(CreateCollectionUseCase.parseKgToGrams('1e999'), isNull);
      expect(CreateCollectionUseCase.parseKgToGrams('2,6'), 2600);
    });

    test('Teslimat makbuzu kullanılan puan oranını taşır', () async {
      final outcome = await sl<CreateCollectionUseCase>().execute(
        student: _student,
        materialType: MaterialType.plastic,
        weightKgText: '2,6',
        collectorId: 'c-1',
      );
      expect(outcome.success, isTrue);
      expect(outcome.payload?.points, 260);
      expect(outcome.payload?.pointsPerKg, 100);
    });
  });

  group('Regresyon — puan oranları ve seed', () {
    test('Geçersiz oran güncellemesi reddedilir, değer değişmez', () async {
      final repo = sl<RatesRepository>();
      for (final bad in [0.0, -5.0, double.nan, double.infinity, 1e9]) {
        await expectLater(
          repo.updatePointsPerKg(MaterialType.plastic, bad),
          throwsArgumentError,
        );
      }
      expect(repo.pointsPerKgOf(MaterialType.plastic), 100);
    });

    test('Eksik oran seedRatesOnce ile tamamlanır', () async {
      final ds = sl<LocalDataSource>();
      await ds.rateBox().delete(MaterialType.plastic.id);
      await ds.rateBox().delete(MaterialType.glass.id);
      expect(ds.rateBox().length, 3);
      await ds.seedRatesOnce();
      expect(ds.rateBox().length, 5);
      expect(sl<RatesRepository>().pointsPerKgOf(MaterialType.plastic), 100);
      expect(sl<RatesRepository>().pointsPerKgOf(MaterialType.glass), 50);
    });
  });

  group('Regresyon — yedek içe aktarma', () {
    test('Şema sürümü 0 veya metin reddedilir', () async {
      final repo = sl<BackupRepository>();
      for (final version in [0, -1, '1', 2]) {
        final json =
            '{"schemaVersion":${version is String ? '"$version"' : version},'
            '"records":[]}';
        await expectLater(
          repo.importFromString(json),
          throwsFormatException,
        );
      }
    });

    test('Geçersiz oran mevcut oranı bozmaz; geçerli kayıt eklenir',
        () async {
      final repo = sl<BackupRepository>();
      final json = '{"schemaVersion":1,"records":['
          '{"transactionId":"tx-1","studentId":"s-1","studentName":"Ece",'
          '"className":"5-A","materialType":"plastic","weightGrams":2600,'
          '"points":260,"collectorId":"c-1",'
          '"createdAt":"2026-10-23T12:00:00.000Z"}],'
          '"rates":[{"materialType":"plastic","pointsPerKg":-5,"isActive":true},'
          '{"materialType":"metal","pointsPerKg":200,"isActive":true}]}';
      final imported = await repo.importFromString(json);
      expect(imported, 1);
      expect(sl<RatesRepository>().pointsPerKgOf(MaterialType.plastic), 100);
      expect(sl<RatesRepository>().pointsPerKgOf(MaterialType.metal), 200);

      // Aynı yedeği birleştirmek mevcut kaydı saymaz.
      final again = await repo.importFromString(json);
      expect(again, 0);
      expect(sl<CollectionRepository>().all().length, 1);
    });

    test('replace önce doğrular; geçersiz kayıtlar atlanır', () async {
      final ds = sl<LocalDataSource>();
      await sl<CollectionRepository>().add(
        transactionId: 'old',
        studentId: 's',
        studentName: 'Eski',
        className: '5-A',
        materialType: MaterialType.paper,
        weightGrams: 1000,
        points: 80,
        collectorId: 'c',
        createdAt: DateTime.now(),
      );
      final json = '{"schemaVersion":1,"records":['
          '{"transactionId":"new","studentId":"s","studentName":"Yeni",'
          '"className":"5-A","materialType":"glass","weightGrams":500,'
          '"points":25,"collectorId":"c",'
          '"createdAt":"2026-10-23T12:00:00.000Z"},'
          '{"transactionId":"bad","studentId":"s","materialType":"plastic",'
          '"weightGrams":-10,"points":-1,"createdAt":"bozuk"}]}';
      final imported = await sl<BackupRepository>().importFromString(
        json,
        replace: true,
      );
      expect(imported, 1);
      expect(ds.records().containsKey('old'), isFalse);
      expect(ds.records().containsKey('bad'), isFalse);
      expect(ds.records().containsKey('new'), isTrue);
    });
  });

  group('Regresyon — çift kayıt ve cubit yaşam döngüsü', () {
    test('WeighingCubit çift submit tek kayıt oluşturur', () async {
      final cubit = WeighingCubit();
      await cubit.initForStudent(_student);
      cubit.selectMaterial(MaterialType.plastic);
      cubit.setWeightText('2,6');
      expect(cubit.state.previewPoints, 260);

      final futures = [cubit.submit(), cubit.submit()];
      await Future.wait(futures);

      expect(cubit.state.status, WeighingStatus.done);
      expect(cubit.state.receipt, isNotNull);
      expect(sl<CollectionRepository>().all().length, 1);
      expect(sl<CollectionRepository>().all().first.studentId, 'student-1');

      await cubit.close();
      // Kapatıldıktan sonra yayınlanan olay StateError fırlatmamalı.
      sl<DataChangeBus>().notify(DataChangeType.collections);
      sl<DataChangeBus>().notify(DataChangeType.rates);
    });

    test('İleri tarihli kayıtlar haftalık özet ve geçmişe girmez', () async {
      final now = DateTime.now();
      final repo = sl<CollectionRepository>();
      await repo.add(
        transactionId: 'future',
        studentId: 's',
        studentName: 'Gelecek',
        className: '5-A',
        materialType: MaterialType.plastic,
        weightGrams: 5000,
        points: 500,
        collectorId: 'c',
        createdAt: now.add(const Duration(days: 2)),
      );
      await repo.add(
        transactionId: 'today',
        studentId: 's',
        studentName: 'Bugün',
        className: '5-A',
        materialType: MaterialType.plastic,
        weightGrams: 2600,
        points: 260,
        collectorId: 'c',
        createdAt: now,
      );

      final home = HomeCubit();
      expect(home.state.todayWeightGrams, 2600);
      expect(home.state.weekWeightGrams, 2600);
      expect(home.state.recent.length, 2);

      final history = HistoryCubit()..setRange(HistoryRange.sevenDays);
      expect(history.state.records.map((r) => r.transactionId), ['today']);

      await home.close();
      await history.close();
    });
  });
}
