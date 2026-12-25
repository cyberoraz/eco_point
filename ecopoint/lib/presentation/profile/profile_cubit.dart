import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/qr_payload.dart';
import '../../data/models/achievement.dart';
import '../../data/models/point_transaction.dart';
import '../../data/repositories/achievement_service.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/receipts_repository.dart';
import '../../data/models/student_profile.dart';

class ProfileState {
  const ProfileState({
    required this.loading,
    this.profile,
    required this.balance,
    required this.totalWeightGrams,
    required this.achievements,
    required this.totalDefinitions,
  });

  final bool loading;
  final StudentProfile? profile;
  final int balance;
  final int totalWeightGrams;
  final List<Achievement> achievements;
  final int totalDefinitions;

  static const initial = ProfileState(
    loading: true,
    balance: 0,
    totalWeightGrams: 0,
    achievements: [],
    totalDefinitions: 0,
  );
}

/// Profil ekranı state — QR kodu, rozetler ve özet istatistikler.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit() : super(ProfileState.initial) {
    _sub = sl<DataChangeBus>().stream.listen((_) => refresh());
    refresh();
  }

  late StreamSubscription<DataChangeType> _sub;

  Future<void> refresh() async {
    final profile = await sl<ProfileRepository>().getActive();
    final receipts = sl<ReceiptsRepository>();
    final achievements = sl<AchievementService>();
    final List<PointTransaction> recent = sl<PointsRepository>().all();
    emit(
      ProfileState(
        loading: false,
        profile: profile,
        balance: sl<PointsRepository>().balance(),
        totalWeightGrams: receipts.totalWeightGrams(),
        achievements: achievements.unlocked(),
        totalDefinitions: AchievementCatalog.all.length,
      ),
    );
    // Yalnız uyarı: recent şu an kullanılmıyor, dilimlenmedi.
    recent.isEmpty;
  }

  /// Öğrenci QR payload'u oluşturur (QR ekranda gösterilmeden önce).
  StudentQrPayload? buildStudentQr() {
    final p = state.profile;
    if (p == null) {
      return null;
    }
    return StudentQrPayload(
      version: QrVersionHelper.current,
      studentId: p.id,
      name: p.fullName,
      className: p.className,
    );
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}

/// QR sürüm yardımcıları codec ile eşleşir.
abstract final class QrVersionHelper {
  static const int current = 1;
}
