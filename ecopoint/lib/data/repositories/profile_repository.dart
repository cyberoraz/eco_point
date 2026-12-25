import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../datasources/local_data_source.dart';
import '../models/student_profile.dart';

/// Öğrenci profillerini ve aktif profili yönetir.
///
/// Aktif profil ID'si SharedPreferences'ta, profillerin kendisi Hive'da
/// tutulur; uygulama yeniden açıldığında profil korunur.
class ProfileRepository {
  static const _activeProfileKey = 'ecopoint_active_student_id';

  ProfileRepository(this._bus);

  final DataChangeBus _bus;

  LocalDataSource get _ds => sl<LocalDataSource>();

  Future<bool> hasAnyProfile() async => _ds.profiles().isNotEmpty;

  List<StudentProfile> getAll() =>
      _ds.profiles().values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  StudentProfile? get(String id) => _ds.profiles().get(id);

  /// SharedPreferences'tan aktif profil ID'sini okur, Hive'da profili arar.
  /// ID bozuk/profil silinmişse değeri temizler.
  Future<StudentProfile?> getActive() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_activeProfileKey);
    if (id == null) {
      return null;
    }
    final profile = _ds.profiles().get(id);
    if (profile == null) {
      await prefs.remove(_activeProfileKey);
    }
    return profile;
  }

  Future<void> setActive(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeProfileKey, id);
  }

  Future<StudentProfile> create({
    required String fullName,
    required String schoolName,
    required String className,
    required String avatar,
    String? studentNumber,
  }) async {
    final profile = StudentProfile(
      id: const Uuid().v4(),
      fullName: fullName.trim(),
      schoolName: schoolName.trim(),
      className: className.trim(),
      avatar: avatar,
      studentNumber: (studentNumber ?? '').trim(),
      createdAt: DateTime.now(),
    );
    await _ds.profiles().put(profile.id, profile);
    await setActive(profile.id);
    _bus.notify(DataChangeType.profile);
    return profile;
  }

  Future<void> update(StudentProfile profile) async {
    await _ds.profiles().put(profile.id, profile);
    _bus.notify(DataChangeType.profile);
  }
}
