import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'package:ecopoint/core/data/data_change_bus.dart';
import 'package:ecopoint/core/qr/material_type.dart';
import 'package:ecopoint/core/qr/qr_payload.dart';
import 'package:ecopoint/core/utils/formatters.dart';
import 'package:ecopoint/data/datasources/local_data_source.dart';
import 'package:ecopoint/data/models/collection_receipt.dart';
import 'package:ecopoint/data/models/point_transaction.dart';
import 'package:ecopoint/data/models/reward.dart';
import 'package:ecopoint/data/repositories/achievement_service.dart';
import 'package:ecopoint/data/repositories/notifications_repository.dart';
import 'package:ecopoint/data/repositories/points_repository.dart';
import 'package:ecopoint/data/repositories/profile_repository.dart';
import 'package:ecopoint/data/repositories/receipts_repository.dart';
import 'package:ecopoint/data/repositories/rewards_repository.dart';
import 'package:ecopoint/domain/usecases/import_receipt_usecase.dart';
import 'package:ecopoint/domain/usecases/purchase_reward_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

CollectionReceipt receiptNamed(String txId, DateTime at) {
  return CollectionReceipt(
    transactionId: txId,
    studentId: 'benim-id',
    materialType: MaterialType.plastic,
    weightGrams: 2600,
    points: 260,
    collectorId: '',
    collectionPoint: '',
    createdAt: at,
    importedAt: at,
  );
}

CollectionReceiptQrPayload payloadNamed(
  String txId, {
  String studentId = 'benim-id',
}) {
  return CollectionReceiptQrPayload(
    version: 1,
    transactionId: txId,
    studentId: studentId,
    materialType: MaterialType.plastic,
    weightGrams: 2600,
    points: 260,
    createdAt: DateTime.now(),
  );
}

void main() {
  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('ecopoint_test');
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
    // Meta box'ı da temizle ki seed testleri her seferinde taze çalışsın;
    // seed testi bu sayede meta bayrağı sıfırlandığı için yeniden çalışır.
    await sl<LocalDataSource>().metaBox().clear();
    await sl<LocalDataSource>().receipts().clear();
    await sl<LocalDataSource>().pointTransactions().clear();
    await sl<LocalDataSource>().rewardsBox().clear();
    await sl<LocalDataSource>().rewardOrders().clear();
    await sl<LocalDataSource>().notifications().clear();
    await sl<LocalDataSource>().achievements().clear();
    await sl<LocalDataSource>().profiles().clear();
  });

  group('Local storage — serialization ve kalıcılık', () {
    test('Teslimat kaydı Hive kutusunda saklanır ve geri okunur', () async {
      final at = DateTime.utc(2026, 10, 23, 12);
      sl<LocalDataSource>().receipts().put(
        receiptNamed('tx-persist-1', at).transactionId,
        receiptNamed('tx-persist-1', at),
      );
      final loaded = sl<LocalDataSource>().receipts().get('tx-persist-1');
      expect(loaded, isNotNull);
      expect(loaded?.points, 260);
      expect(loaded?.weightGrams, 2600);
      expect(loaded?.materialType, MaterialType.plastic);
    });

    test('Puan hareketi serialization korunur', () async {
      final tx = PointTransaction(
        id: 'tx-1',
        sourceTransactionId: 'src-1',
        type: PointTxType.earn,
        points: 100,
        description: 'Plastik teslim edildi · 1,0 kg',
        createdAt: DateTime(2026, 10, 23),
      );
      await sl<LocalDataSource>().pointTransactions().put(tx.id, tx);
      final loaded = sl<LocalDataSource>().pointTransactions().get('tx-1');
      expect(loaded?.type, PointTxType.earn);
      expect(loaded?.points, 100);
      expect(loaded?.sourceTransactionId, 'src-1');
    });

    test('Ödül kataloğu seed edilir ve yeniden açılışta korunur', () async {
      // Yeniden seed (openAll sonrası tekrar çağrılmış gibi davranır).
      await sl<LocalDataSource>().seedRewardsOnce();
      final rewards = sl<LocalDataSource>().rewardsBox();
      expect(rewards.keys, isNotEmpty);
      expect(rewards.get('reward_notebook')?.name, 'Defter');
    });
  });

  group('ImportReceiptUseCase — teslimat onay kuralları', () {
    test('Başka öğrenciye ait teslimat reddedilir', () async {
      final wrong = await sl<ImportReceiptUseCase>().execute(
        payload: payloadNamed('tx-wrong', studentId: 'baskasi'),
        studentId: 'benim-id',
      );
      expect(wrong.success, isFalse);
      expect(wrong.failureReason, 'wrong_student');
      expect(sl<PointsRepository>().balance(), 0);
    });

    test('Aynı transactionId iki kez puanlanmaz', () async {
      final first = await sl<ImportReceiptUseCase>().execute(
        payload: payloadNamed('tx-dup'),
        studentId: 'benim-id',
      );
      expect(first.success, isTrue);

      final second = await sl<ImportReceiptUseCase>().execute(
        payload: payloadNamed('tx-dup'),
        studentId: 'benim-id',
      );
      expect(second.success, isFalse);
      expect(second.failureReason, 'duplicate');

      expect(sl<PointsRepository>().balance(), 260);
      expect(
        sl<PointsRepository>()
            .all()
            .where((t) => t.type == PointTxType.earn)
            .length,
        1,
      );
    });

    test('Onaylanan teslimat puan, bildirim ve ilk rozet oluşturur', () async {
      final outcome = await sl<ImportReceiptUseCase>().execute(
        payload: payloadNamed('tx-ok'),
        studentId: 'benim-id',
      );
      expect(outcome.success, isTrue);
      expect(sl<PointsRepository>().balance(), 260);
      expect(sl<NotificationsRepository>().all(), isNotEmpty);
      expect(sl<AchievementService>().unlocked(), isNotEmpty);
      expect(outcome.newAchievements, isNotEmpty);
    });

    test(
      'Çok kalemli otomat makbuzu öğrenci kontrolü olmadan puanlanır',
      () async {
        final payload = CollectionReceiptQrPayload(
          version: 2,
          transactionId: 'tx-otomat-1',
          studentId: '',
          materialType: MaterialType.plastic,
          weightGrams: 2200,
          points: 200,
          createdAt: DateTime.now(),
          items: const [
            ReceiptLine(
              materialType: MaterialType.plastic,
              weightGrams: 1200,
              points: 120,
            ),
            ReceiptLine(
              materialType: MaterialType.paper,
              weightGrams: 1000,
              points: 80,
            ),
          ],
        );
        final outcome = await sl<ImportReceiptUseCase>().execute(
          payload: payload,
          studentId: 'benim-id',
        );
        expect(outcome.success, isTrue);
        expect(sl<PointsRepository>().balance(), 200);
        final receipt = outcome.receipt!;
        expect(receipt.isMultiItem, isTrue);
        expect(receipt.items, hasLength(2));
        expect(receipt.studentId, 'benim-id');
        final weights = sl<ReceiptsRepository>().weightByMaterial();
        expect(weights[MaterialType.plastic], 1200);
        expect(weights[MaterialType.paper], 1000);

        final duplicate = await sl<ImportReceiptUseCase>().execute(
          payload: payload,
          studentId: 'benim-id',
        );
        expect(duplicate.success, isFalse);
        expect(duplicate.failureReason, 'duplicate');
        expect(sl<PointsRepository>().balance(), 200);
      },
    );

    test('Kalem puanı tutarsız otomat makbuzu reddedilir', () async {
      final payload = CollectionReceiptQrPayload(
        version: 2,
        transactionId: 'tx-otomat-bad',
        studentId: '',
        materialType: MaterialType.plastic,
        weightGrams: 1200,
        points: 500,
        createdAt: DateTime.now(),
        items: const [
          ReceiptLine(
            materialType: MaterialType.plastic,
            weightGrams: 1200,
            points: 500,
          ),
        ],
      );
      final outcome = await sl<ImportReceiptUseCase>().execute(
        payload: payload,
        studentId: 'benim-id',
      );
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'invalid_receipt');
      expect(sl<PointsRepository>().balance(), 0);
    });
  });

  group('PurchaseRewardUseCase — ödül satın alma kuralları', () {
    test('Yetersiz puanla satın alınamaz', () async {
      final reward = Reward(
        id: 'r1',
        name: 'Defter',
        description: 'Defter',
        imagePath: 'assets/images/reward_notebook.png',
        pointsCost: 250,
        stock: 3,
        category: 'Kırtasiye',
        isActive: true,
      );
      await sl<LocalDataSource>().rewardsBox().put(reward.id, reward);

      final outcome = await sl<PurchaseRewardUseCase>().execute(rewardId: 'r1');
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'insufficient_points');
      expect(sl<PointsRepository>().balance(), 0);
      expect(sl<LocalDataSource>().rewardOrders().length, 0);
      // Stok azalmadı (hatalı işlemde puan ve stok bozulmaz).
      expect(sl<LocalDataSource>().rewardsBox().get('r1')?.stock, 3);
    });

    test('Stokta olmayan ürün satın alınamaz', () async {
      final reward = Reward(
        id: 'r2',
        name: 'Çanta',
        description: 'Sırt çantası',
        imagePath: 'assets/images/reward_backpack.png',
        pointsCost: 100,
        stock: 0,
        category: 'Geri Dönüşümlü',
        isActive: true,
      );
      await sl<LocalDataSource>().rewardsBox().put(reward.id, reward);
      await sl<PointsRepository>().add(
        type: PointTxType.earn,
        points: 500,
        description: 'Başlangıç',
      );

      final outcome = await sl<PurchaseRewardUseCase>().execute(rewardId: 'r2');
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'out_of_stock');
      expect(sl<PointsRepository>().balance(), 500);
    });

    test('Satış dışı (inactive) ürün satın alınamaz', () async {
      final reward = Reward(
        id: 'r3',
        name: 'Matara',
        description: 'Matara',
        imagePath: 'assets/images/reward_bottle.png',
        pointsCost: 100,
        stock: 5,
        category: 'Geri Dönüşümlü',
        isActive: false,
      );
      await sl<LocalDataSource>().rewardsBox().put(reward.id, reward);
      await sl<PointsRepository>().add(
        type: PointTxType.earn,
        points: 500,
        description: 'Başlangıç',
      );

      final outcome = await sl<PurchaseRewardUseCase>().execute(rewardId: 'r3');
      expect(outcome.success, isFalse);
      expect(outcome.failureReason, 'inactive');
    });

    test(
      'Başarılı satın alma: bakiye düşer, stok azalır, sipariş oluşur',
      () async {
        final reward = Reward(
          id: 'r4',
          name: 'Kalem Seti',
          description: 'Kalem seti',
          imagePath: 'assets/images/reward_pencilset.png',
          pointsCost: 250,
          stock: 3,
          category: 'Kırtasiye',
          isActive: true,
        );
        await sl<LocalDataSource>().rewardsBox().put(reward.id, reward);
        await sl<PointsRepository>().add(
          type: PointTxType.earn,
          points: 300,
          description: 'Başlangıç',
        );

        final outcome = await sl<PurchaseRewardUseCase>().execute(
          rewardId: 'r4',
        );
        expect(
          outcome.success,
          isTrue,
          reason: 'reason: ${outcome.failureReason}',
        );
        expect(outcome.newBalance, 50); // 300 − 250
        expect(sl<PointsRepository>().balance(), 50);
        final updated = sl<LocalDataSource>().rewardsBox().get('r4');
        expect(updated?.stock, 2);
        expect(sl<LocalDataSource>().rewardOrders().length, 1);
        // Spend hareketi siparişle ilişkilidir.
        final orders = sl<LocalDataSource>().rewardOrders().values.toList();
        final spend = sl<PointsRepository>()
            .all()
            .where((t) => t.type == PointTxType.spend)
            .firstOrNull;
        expect(spend?.points, 250);
        expect(
          spend?.sourceTransactionId,
          orders.isEmpty ? null : orders.first.id,
        );
      },
    );
  });

  group('PointsRepository — bakiye hareketlerden türetilir', () {
    test('Earn − spend doğru hesaplanır', () async {
      await sl<PointsRepository>().add(
        type: PointTxType.earn,
        points: 260,
        description: 'teslimat',
      );
      await sl<PointsRepository>().add(
        type: PointTxType.spend,
        points: 100,
        description: 'ödül',
      );
      expect(sl<PointsRepository>().balance(), 160);
    });
  });

  group('Formatters', () {
    test('2600 gram → 2,6 kg biçimlenir', () {
      expect(Formatters.weight(2600), '2,6 kg');
    });
    test('Karbon tahmini boş döndürülmez', () {
      expect(Formatters.carbon(6.876), isNotEmpty);
    });
  });

  group('ProfileRepository — yerel profil', () {
    test("Profil oluşturulur ve SharedPreferences'a yazılır", () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = sl<ProfileRepository>();
      final p = await repo.create(
        fullName: 'Test Öğrenci',
        schoolName: 'Atatürk Okulu',
        className: '5-A',
        avatar: 'assets/images/avatar_girl.png',
      );
      expect(p.id, isNotEmpty);
      final active = await repo.getActive();
      expect(active?.id, p.id);
    });
  });
}
