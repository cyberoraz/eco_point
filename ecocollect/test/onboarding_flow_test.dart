import 'dart:io';

import 'package:ecocollect/core/data/data_change_bus.dart';
import 'package:ecocollect/core/di.dart';
import 'package:ecocollect/data/datasources/local_data_source.dart';
import 'package:ecocollect/data/repositories/backup_repository.dart';
import 'package:ecocollect/data/repositories/collection_repository.dart';
import 'package:ecocollect/data/repositories/collector_profile_repository.dart';
import 'package:ecocollect/data/repositories/rates_repository.dart';
import 'package:ecocollect/domain/usecases/create_collection_usecase.dart';
import 'package:ecocollect/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('ecocollect_ui_test');
  });

  setUp(() async {
    if (sl.isRegistered<LocalDataSource>()) {
      await sl.reset();
    }
    final ds = LocalDataSource();
    await ds.initForTest(tempDir.path);
    final bus = DataChangeBus();
    sl
      ..registerSingleton<LocalDataSource>(ds)
      ..registerSingleton<DataChangeBus>(bus)
      ..registerSingleton<CollectorProfileRepository>(
        CollectorProfileRepository(ds),
      )
      ..registerSingleton<CollectionRepository>(CollectionRepository(ds))
      ..registerSingleton<RatesRepository>(RatesRepository(bus))
      ..registerSingleton<BackupRepository>(BackupRepository(ds))
      ..registerSingleton<CreateCollectionUseCase>(CreateCollectionUseCase());
  });

  testWidgets(
    'Onboarding sonrası görevli adı ve toplama noktası ana sayfada görünür',
    (tester) async {
      await tester.pumpWidget(const EcoCollectApp());
      // Splash ekranı 800 ms bekledikten sonra onboarding'e yönlendirir.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Jogapkär işgäriň profilini döret'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Ahmet Yılmaz');
      await tester.enterText(find.byType(TextField).at(1), 'Okul Bahçesi');
      await tester.tap(find.text('Başla'));
      // Hive yazımı gerçek async I/O olduğu için test ortamında
      // runAsync ile tamamlanmasına izin verilir.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('EcoCollect'), findsWidgets);
      expect(find.textContaining('Ahmet'), findsWidgets);
      expect(find.text('Okul Bahçesi'), findsWidgets);
      expect(await sl<CollectorProfileRepository>().hasAnyProfile(), isTrue);

      // Uygulama yeniden açıldığında profil diskten yüklenmeli ve
      // görevli adı ana sayfada görünmeye devam etmeli.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pumpWidget(const EcoCollectApp());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.textContaining('Ahmet'), findsWidgets);
      expect(find.text('Okul Bahçesi'), findsWidgets);
    },
  );
}
