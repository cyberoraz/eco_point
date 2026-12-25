import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../data/models/collection_receipt.dart';
import '../../data/models/point_transaction.dart';
import '../../data/models/student_profile.dart';
import '../../data/repositories/achievement_service.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/receipts_repository.dart';
import '../../core/l10n/app_strings.dart';

class DashboardState {
  DashboardState({
    required this.loading,
    this.profile,
    required this.balance,
    required this.totalWeightGrams,
    required this.weekWeightGrams,
    required this.carbonKg,
    required this.levelName,
    required this.levelProgress,
    required this.levelNumber,
    required this.toolRecentTx,
    this.recentReceipts = const [],
    required this.goalProgress,
    required this.unreadNotifications,
  });

  final bool loading;
  final StudentProfile? profile;
  final int balance;
  final int totalWeightGrams;
  final int weekWeightGrams;
  final double carbonKg;
  final String levelName;
  final double levelProgress;
  final int levelNumber;
  final List<PointTransaction> toolRecentTx;
  final List<CollectionReceipt> recentReceipts;
  final double goalProgress;
  final int unreadNotifications;

  static DashboardState get initial => DashboardState(
    loading: true,
    profile: null,
    balance: 0,
    totalWeightGrams: 0,
    weekWeightGrams: 0,
    carbonKg: 0,
    levelName: tr('Fidan'),
    levelProgress: 0,
    levelNumber: 1,
    toolRecentTx: [],
    recentReceipts: [],
    goalProgress: 0,
    unreadNotifications: 0,
  );

  DashboardState copyWith({
    bool? loading,
    StudentProfile? profile,
    int? balance,
    int? totalWeightGrams,
    int? weekWeightGrams,
    double? carbonKg,
    String? levelName,
    double? levelProgress,
    int? levelNumber,
    List<PointTransaction>? recent,
    List<CollectionReceipt>? recentReceipts,
    double? goalProgress,
    int? unreadNotifications,
  }) {
    return DashboardState(
      loading: loading ?? this.loading,
      profile: profile ?? this.profile,
      balance: balance ?? this.balance,
      totalWeightGrams: totalWeightGrams ?? this.totalWeightGrams,
      weekWeightGrams: weekWeightGrams ?? this.weekWeightGrams,
      carbonKg: carbonKg ?? this.carbonKg,
      levelName: levelName ?? this.levelName,
      levelProgress: levelProgress ?? this.levelProgress,
      levelNumber: levelNumber ?? this.levelNumber,
      toolRecentTx: recent ?? toolRecentTx,
      recentReceipts: recentReceipts ?? this.recentReceipts,
      goalProgress: goalProgress ?? this.goalProgress,
      unreadNotifications: unreadNotifications ?? this.unreadNotifications,
    );
  }
}

/// Ana sayfa istatistikleri. Veriler hareketlerden ve teslimatlardan
/// türetilir; bakiye ayrıca saklanmaz.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit() : super(DashboardState.initial) {
    _sub = sl<DataChangeBus>().stream.listen((_) => refresh());
    refresh();
  }

  late StreamSubscription<DataChangeType> _sub;

  Future<void> refresh() async {
    final receipts = sl<ReceiptsRepository>();
    final points = sl<PointsRepository>();
    final achievements = sl<AchievementService>();
    final notifications = sl<NotificationsRepository>();
    final profile = await sl<ProfileRepository>().getActive();
    if (isClosed) {
      return;
    }

    // Hafta: pazartesi 00:00 ile şu an arası (ileri tarihli kayıtlar hariç).
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStartDay = today.subtract(Duration(days: now.weekday - 1));

    final all = receipts.all();
    final totalGrams = all.fold(0, (s, r) => s + r.weightGrams);
    final weekGrams = all
        .where(
          (r) =>
              !r.createdAt.isBefore(weekStartDay) && !r.createdAt.isAfter(now),
        )
        .fold(0, (s, r) => s + r.weightGrams);

    // Karbon tasarrufu tahmini (varsayımsal katsayılar, AppConstants).
    var carbon = 0.0;
    final byMaterial = receipts.weightByMaterial();
    byMaterial.forEach((m, grams) {
      final factor = AppConstants.carbonFactorKgPerKg[m.id] ?? 0.0;
      carbon += grams / 1000.0 * factor;
    });

    final level = achievements.computeLevel();
    final goal = (AppConstants.weeklyGoalKg * 1000).toDouble();
    final goalProgress = goal <= 0 ? 0.0 : (weekGrams / goal).clamp(0.0, 1.0);

    emit(
      DashboardState(
        loading: false,
        profile: profile,
        balance: points.balance(),
        totalWeightGrams: totalGrams,
        weekWeightGrams: weekGrams,
        carbonKg: carbon,
        levelName: level.name,
        levelProgress: level.progress,
        levelNumber: level.level,
        toolRecentTx: points.all().take(5).toList(),
        recentReceipts: all.take(4).toList(),
        goalProgress: goalProgress,
        unreadNotifications: notifications.unreadCount(),
      ),
    );
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}

/// Ekranlar arasında tür seçimi vb. için yardımcı uzantı.
extension MaterialTypeX on MaterialType {
  String get displayLabel => label;
}
