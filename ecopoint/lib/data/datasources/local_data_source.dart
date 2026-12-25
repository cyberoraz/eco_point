import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/qr/material_type.dart';
import '../../data/models/achievement.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/collection_receipt.dart';
import '../../data/models/point_transaction.dart';
import '../../data/models/reward.dart';
import '../../data/models/reward_order.dart';
import '../../data/models/student_profile.dart';

/// Hive box isimleri.
abstract final class BoxNames {
  static const profiles = 'ecopoint_profiles';
  static const receipts = 'ecopoint_receipts';
  static const pointTx = 'ecopoint_point_transactions';
  static const rewards = 'ecopoint_rewards';
  static const rewardOrders = 'ecopoint_reward_orders';
  static const achievements = 'ecopoint_achievements';
  static const notifications = 'ecopoint_notifications';
  static const meta = 'ecopoint_meta';
}

/// Hive local veri kaynağı: kutuları açar, adapter'ları kaydeder,
/// ödül katalogunu seed eder ve tüm veriyi sıfırlar.
class LocalDataSource {
  /// Varsayılan ödül kataloğu (id: ad, açıklama, görsel, puan, stok, kategori).
  static const Map<String, (String, String, String, int, int, String)>
  defaultRewards = {
    'reward_notebook': (
      'Defter',
      '60 yaprak çizgili defter',
      'assets/images/reward_notebook.png',
      250,
      12,
      'Kırtasiye',
    ),
    'reward_pencilset': (
      'Kalem Seti',
      '12 renk kalem seti',
      'assets/images/reward_pencilset.png',
      300,
      15,
      'Kırtasiye',
    ),
    'reward_folder': (
      'Geri Dönüşümlü Klasör',
      '%100 geri dönüştürülmüş karton klasör',
      'assets/images/reward_folder.png',
      150,
      20,
      'Geri Dönüştürülmüş',
    ),
    'reward_crayons': (
      'Boya Kalemleri',
      '24 renk boya kalemi',
      'assets/images/reward_crayons.png',
      450,
      10,
      'Kırtasiye',
    ),
    'reward_book': (
      'Kitap',
      'Yaş grubuna uygun okuma kitabı',
      'assets/images/reward_book.png',
      600,
      8,
      'Kitap',
    ),
    'reward_bottle': (
      'Matara',
      'Geri dönüşümlü malzemeden su matarası',
      'assets/images/reward_bottle.png',
      1000,
      6,
      'Geri Dönüştürülmüş',
    ),
    'reward_badge': (
      'Dünya Kahramanı Rozeti',
      'Kolektif başarı rozeti',
      'assets/images/reward_badge.png',
      800,
      25,
      'Rozet',
    ),
    'reward_backpack': (
      'Sırt Çantası',
      'Dayanıklı, geri dönüşümlü kumaştan okul çantası',
      'assets/images/reward_backpack.png',
      1500,
      4,
      'Geri Dönüştürülmüş',
    ),
  };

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
      Hive.registerAdapter(StudentProfileAdapter());
      Hive.registerAdapter(CollectionReceiptAdapter());
      Hive.registerAdapter(PointTransactionAdapter());
      Hive.registerAdapter(RewardAdapter());
      Hive.registerAdapter(RewardOrderAdapter());
      Hive.registerAdapter(AchievementAdapter());
      Hive.registerAdapter(AppNotificationAdapter());
      _adaptersRegistered = true;
    }

    await Hive.openBox<StudentProfile>(BoxNames.profiles);
    await Hive.openBox<CollectionReceipt>(BoxNames.receipts);
    await Hive.openBox<PointTransaction>(BoxNames.pointTx);
    await Hive.openBox<Reward>(BoxNames.rewards);
    await Hive.openBox<RewardOrder>(BoxNames.rewardOrders);
    await Hive.openBox<Achievement>(BoxNames.achievements);
    await Hive.openBox<AppNotification>(BoxNames.notifications);
    await Hive.openBox<dynamic>(BoxNames.meta);

    await seedRewardsOnce();
  }

  Future<void> seedRewardsOnce() async {
    final rewards = Hive.box<Reward>(BoxNames.rewards);
    final meta = Hive.box<dynamic>(BoxNames.meta);
    if (meta.get('rewards_seeded_v1') == true) {
      return;
    }
    if (rewards.isEmpty) {
      defaultRewards.forEach((id, tuple) {
        rewards.put(
          id,
          Reward(
            id: id,
            name: tuple.$1,
            description: tuple.$2,
            imagePath: tuple.$3,
            pointsCost: tuple.$4,
            stock: tuple.$5,
            category: tuple.$6,
            isActive: true,
          ),
        );
      });
    }
    await meta.put('rewards_seeded_v1', true);
  }

  // Accessors ----------------------------------------------------------------

  Box<StudentProfile> profiles() => Hive.box<StudentProfile>(BoxNames.profiles);
  Box<CollectionReceipt> receipts() =>
      Hive.box<CollectionReceipt>(BoxNames.receipts);
  Box<PointTransaction> pointTransactions() =>
      Hive.box<PointTransaction>(BoxNames.pointTx);
  Box<Reward> rewardsBox() => Hive.box<Reward>(BoxNames.rewards);
  Box<RewardOrder> rewardOrders() =>
      Hive.box<RewardOrder>(BoxNames.rewardOrders);
  Box<Achievement> achievements() =>
      Hive.box<Achievement>(BoxNames.achievements);
  Box<AppNotification> notifications() =>
      Hive.box<AppNotification>(BoxNames.notifications);

  /// Tüm yerel veriyi sıfırlar (onay diyaloğu sonrası çağrılır).
  Future<void> resetAll() async {
    await profiles().clear();
    await receipts().clear();
    await pointTransactions().clear();
    await rewardsBox().clear();
    await rewardOrders().clear();
    await achievements().clear();
    await notifications().clear();
    await metaBox().clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await seedRewardsOnce();
  }

  Box<dynamic> metaBox() => Hive.box<dynamic>(BoxNames.meta);

  // Material type helpers (referans için saklandı)
  static List<MaterialType> get materialTypes => MaterialType.values;
}
