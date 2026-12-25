import 'package:get_it/get_it.dart';

import '../data/datasources/local_data_source.dart';
import '../data/repositories/backup_repository.dart';
import '../data/repositories/collection_repository.dart';
import '../data/repositories/collector_profile_repository.dart';
import '../data/repositories/rates_repository.dart';
import '../domain/usecases/create_collection_usecase.dart';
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

  sl.registerSingleton<LocalDataSource>(ds);
  sl.registerSingleton<DataChangeBus>(bus);
  sl.registerSingleton<CollectorProfileRepository>(CollectorProfileRepository(ds));
  sl.registerSingleton<CollectionRepository>(CollectionRepository(ds));
  sl.registerSingleton<RatesRepository>(RatesRepository(bus));
  sl.registerSingleton<BackupRepository>(BackupRepository(ds));
  sl.registerSingleton<CreateCollectionUseCase>(CreateCollectionUseCase());
}
