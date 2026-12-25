import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../datasources/local_data_source.dart';
import '../models/collector_profile.dart';

/// Görevli profili yönetimi (yerel, kimlik doğrulaması değildir).
class CollectorProfileRepository {
  static const _activeProfileKey = 'ecocollect_active_collector_id';

  CollectorProfileRepository(this._ds);
  final LocalDataSource _ds;

  Future<bool> hasAnyProfile() async => _ds.collectorProfiles().isNotEmpty;

  List<CollectorProfile> getAll() => _ds.collectorProfiles().values.toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  CollectorProfile? get(String id) => _ds.collectorProfiles().get(id);

  Future<CollectorProfile?> getActive() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_activeProfileKey);
    if (id == null) {
      return null;
    }
    final profile = _ds.collectorProfiles().get(id);
    if (profile == null) {
      await prefs.remove(_activeProfileKey);
    }
    return profile;
  }

  Future<void> setActive(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeProfileKey, id);
  }

  Future<CollectorProfile> create({
    required String fullName,
    required String collectionPoint,
  }) async {
    final profile = CollectorProfile(
      id: const Uuid().v4(),
      fullName: fullName.trim(),
      collectionPoint: collectionPoint.trim(),
      createdAt: DateTime.now(),
    );
    await _ds.collectorProfiles().put(profile.id, profile);
    await setActive(profile.id);
    return profile;
  }

  Future<void> update(CollectorProfile profile) async {
    await _ds.collectorProfiles().put(profile.id, profile);
  }
}
