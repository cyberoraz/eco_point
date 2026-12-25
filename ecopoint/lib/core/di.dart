import 'package:get_it/get_it.dart';

import '../data/datasources/local_data_source.dart';
import 'ai/ai_settings_store.dart';
import '../data/repositories/achievement_service.dart';
import '../data/repositories/notifications_repository.dart';
import '../data/repositories/points_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/receipts_repository.dart';
import '../data/repositories/rewards_repository.dart';
import 'data/data_change_bus.dart';

final sl = GetIt.instance;

/// Basit DI kayıtları. Uygulama başlarken bir kez çağrılır.
Future<void> configureDependencies() async {
  if (sl.isRegistered<LocalDataSource>()) {
    return; // Testler için tekrar çağrılabilir ama çift kayıt engellenir.
  }

  final ds = LocalDataSource();
  await ds.init();

  final bus = DataChangeBus();

  // AI Kamera ayarları (sağlayıcı + API anahtarı) cihazda saklanır.
  final aiSettings = AiSettingsStore();
  await aiSettings.load();

  sl.registerSingleton<LocalDataSource>(ds);
  sl.registerSingleton<DataChangeBus>(bus);
  sl.registerSingleton<AiSettingsStore>(aiSettings);
  sl.registerSingleton<ProfileRepository>(ProfileRepository(bus));
  sl.registerSingleton<ReceiptsRepository>(ReceiptsRepository(ds));
  sl.registerSingleton<PointsRepository>(PointsRepository(ds));
  sl.registerSingleton<RewardsRepository>(RewardsRepository(bus));
  sl.registerSingleton<NotificationsRepository>(NotificationsRepository(bus));
  sl.registerSingleton<AchievementService>(AchievementService(bus));
}
