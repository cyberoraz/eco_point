import 'dart:io';

import 'package:ecopoint/core/data/data_change_bus.dart';
import 'package:ecopoint/core/qr/material_type.dart';
import 'package:ecopoint/core/qr/qr_codec.dart';
import 'package:ecopoint/core/qr/qr_payload.dart';
import 'package:ecopoint/data/datasources/local_data_source.dart';
import 'package:ecopoint/data/models/point_transaction.dart';
import 'package:ecopoint/data/repositories/achievement_service.dart';
import 'package:ecopoint/data/repositories/notifications_repository.dart';
import 'package:ecopoint/data/repositories/points_repository.dart';
import 'package:ecopoint/data/repositories/profile_repository.dart';
import 'package:ecopoint/data/repositories/receipts_repository.dart';
import 'package:ecopoint/data/repositories/rewards_repository.dart';
import 'package:ecopoint/domain/usecases/import_receipt_usecase.dart';
import 'package:ecopoint/domain/usecases/purchase_reward_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

CollectionReceiptQrPayload payloadWith({
  required String txId,
  int weightGrams = 2600,
  int points = 260,
  double? pointsPerKg,
  MaterialType materialType = MaterialType.plastic,
}) {
  return CollectionReceiptQrPayload(
    version: 1,
    transactionId: txId,
    studentId: 'benim-id',
    materialType: materialType,
    weightGrams: weightGrams,
    points: points,
    createdAt: DateTime.now(),
    pointsPerKg: pointsPerKg,
  );
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final dir = await Directory.systemTemp.createTemp('ecopoint_regression');
    final ds = LocalDataSource();
    await ds.initForTest(dir.path);
    sl.registerSingleton<LocalDataSource>(ds);
    final bus = DataChangeBus();
    sl.registerSingleton<DataChangeBus>(bus);
    sl.registerSingleton<ProfileRepository>(ProfileRepository(bus));
    sl.registerSingleton<ReceiptsRepository>(ReceiptsRepository(ds));
    sl.registerSingleton<PointsRepository>(PointsRepository(ds));
    sl.registerSingleton<RewardsRepository>(RewardsRepository(bus));
    sl.registerSingleton<NotificationsRepository>(NotificationsRepository(bus));
    sl.registerSingleton<AchievementService>(AchievementService(bus));
    sl.registerSingleton<ImportReceiptUseCase>(ImportReceiptUseCase());
    sl.registerSingleton<PurchaseRewardUseCase>(PurchaseRewardUseCase());
  });

  setUp(() async {
    final ds = sl<LocalDataSource>();
    await ds.metaBox().clear();
    await ds.receipts().clear();
    await ds.pointTransactions().clear();
    await ds.rewardsBox().clear();
    await ds.rewardOrders().clear();
    await ds.notifications().clear();
    await ds.achievements().clear();
    await ds.seedRewardsOnce();
  });

  group('Regresyon — satın alma doğrulaması', () {
    test(
      'Negatif veya sıfır adet reddedilir; stok ve bakiye değişmez',
      () async {
        await sl<PointsRepository>().add(
          type: PointTxType.earn,
          points: 500,
          description: 'Test puanı',
        );
        final before = sl<RewardsRepository>().get('reward_notebook')!;
        final beforeStock = before.stock;

        for (final qty in [-1, 0, -100]) {
          final outcome = await sl<PurchaseRewardUseCase>().execute(
            rewardId: 'reward_notebook',
            quantity: qty,
          );
          expect(outcome.success, isFalse);
          expect(outcome.failureReason, 'invalid_quantity');
        }

        expect(
          sl<RewardsRepository>().get('reward_notebook')!.stock,
          beforeStock,
        );
        expect(sl<RewardsRepository>().orders(), isEmpty);
        expect(sl<PointsRepository>().balance(), 500);
      },
    );

    test('Bilinmeyen ürün hata fırlatmadan not_found döner', () async {
      final outcome = await sl<PurchaseRewardUseCase>().execute(
        rewardId: 'olmayan-urun',
      );
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'not_found');
    });
  });

  group('Regresyon — makbuz puanı doğrulaması', () {
    test('Tutarsız puan reddedilir ve hiçbir kayıt yazılmaz', () async {
      for (final payload in [
        payloadWith(txId: 'tx-bad-1', points: 9999),
        payloadWith(txId: 'tx-bad-2', points: 260, pointsPerKg: 200),
        payloadWith(txId: 'tx-bad-3', points: 0),
      ]) {
        final outcome = await sl<ImportReceiptUseCase>().execute(
          payload: payload,
          studentId: 'benim-id',
        );
        expect(outcome.success, isFalse);
        expect(outcome.failureReason, 'invalid_receipt');
      }
      expect(sl<ReceiptsRepository>().all(), isEmpty);
      expect(sl<PointsRepository>().balance(), 0);
      expect(sl<PointsRepository>().all(), isEmpty);
    });

    test(
      'QR içindeki geçerli puan oranıyla tutarlı makbuz kabul edilir',
      () async {
        final payload = payloadWith(
          txId: 'tx-rate',
          points: 312,
          pointsPerKg: 120,
        );
        final encoded = QrCodec.encodeCollectionReceipt(payload);
        final decoded = QrCodec.decode(encoded) as CollectionReceiptQrPayload;
        expect(decoded.pointsPerKg, 120);

        final outcome = await sl<ImportReceiptUseCase>().execute(
          payload: decoded,
          studentId: 'benim-id',
        );
        expect(outcome.success, isTrue);
        expect(sl<PointsRepository>().balance(), 312);
      },
    );

    test('Yeni rozet bildirimi oluşturulur', () async {
      final outcome = await sl<ImportReceiptUseCase>().execute(
        payload: payloadWith(txId: 'tx-badge'),
        studentId: 'benim-id',
      );
      expect(outcome.success, isTrue);
      final notifications = sl<NotificationsRepository>().all();
      expect(
        notifications.any((n) => n.title.startsWith('Yeni rozet')),
        isTrue,
      );
    });
  });
}
