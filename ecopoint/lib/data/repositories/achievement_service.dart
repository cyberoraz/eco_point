import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/constants/app_constants.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../core/data/data_change_bus.dart';
import '../datasources/local_data_source.dart';
import '../models/achievement.dart';
import 'notifications_repository.dart';
import 'receipts_repository.dart';

/// İşlem geçmişinden hesaplanan birikmiş istatistikler.
class StudentStats {
  const StudentStats({
    required this.totalKg,
    required this.deliveryCount,
    required this.kgByMaterial,
  });

  final double totalKg;
  final int deliveryCount;
  final Map<MaterialType, double> kgByMaterial;
}

/// Rozet koşulları işlem geçmişinden hesaplanır; başarım yerelde saklanır.
class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.check,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final bool Function(StudentStats stats) check;
}

abstract final class AchievementCatalog {
  /// Varsayılan rozetler (koşul fonksiyonları sabit olamayacağı için final).
  static final List<AchievementDefinition> all = [
    AchievementDefinition(
      id: 'first_delivery',
      title: 'İlk Teslimat',
      description: 'İlk atık teslimatını tamamladın!',
      icon: 'assets/images/badge_first.png',
      check: (s) => s.deliveryCount >= 1,
    ),
    AchievementDefinition(
      id: 'kg_5',
      title: '5 kg Geri Dönüşüm',
      description: 'Toplamda 5 kilogram atık teslim ettin.',
      icon: 'assets/images/badge_kg5.png',
      check: (s) => s.totalKg >= 5,
    ),
    AchievementDefinition(
      id: 'kg_25',
      title: '25 kg Geri Dönüşüm',
      description: 'Toplamda 25 kilogram atık teslim ettin.',
      icon: 'assets/images/badge_kg25.png',
      check: (s) => s.totalKg >= 25,
    ),
    AchievementDefinition(
      id: 'deliveries_10',
      title: '10 Teslimat',
      description: '10 teslimat tamamlayarak deneyim kazandın.',
      icon: 'assets/images/badge_deliveries.png',
      check: (s) => s.deliveryCount >= 10,
    ),
    AchievementDefinition(
      id: 'plastic_hero',
      title: 'Plastik Kahramanı',
      description: '5 kilogramdan fazla plastik teslim ettin.',
      icon: 'assets/images/badge_plastic.png',
      check: (s) => (s.kgByMaterial[MaterialType.plastic] ?? 0) >= 5,
    ),
    AchievementDefinition(
      id: 'paper_guardian',
      title: 'Kâğıt Koruyucusu',
      description: '5 kilogramdan fazla kâğıt teslim ettin.',
      icon: 'assets/images/badge_paper.png',
      check: (s) => (s.kgByMaterial[MaterialType.paper] ?? 0) >= 5,
    ),
    AchievementDefinition(
      id: 'metal_master',
      title: 'Metal Ustası',
      description: '3 kilogramdan fazla metal teslim ettin.',
      icon: 'assets/images/badge_metal.png',
      check: (s) => (s.kgByMaterial[MaterialType.metal] ?? 0) >= 3,
    ),
    AchievementDefinition(
      id: 'glass_friend',
      title: 'Cam Dostu',
      description: '3 kilogramdan fazla cam teslim ettin.',
      icon: 'assets/images/badge_glass.png',
      check: (s) => (s.kgByMaterial[MaterialType.glass] ?? 0) >= 3,
    ),
  ];
}

class AchievementService {
  AchievementService(this._bus);

  final DataChangeBus _bus;
  LocalDataSource get _ds => sl<LocalDataSource>();
  ReceiptsRepository get _receipts => sl<ReceiptsRepository>();

  List<Achievement> unlocked() {
    final list = _ds.achievements().values.toList()
      ..sort((a, b) => b.unlockedAt.compareTo(a.unlockedAt));
    return list;
  }

  Achievement? getById(String id) => _ds.achievements().get(id);

  StudentStats computeStats() {
    final receipts = _receipts.all();
    final kgByMaterial = {for (final m in MaterialType.values) m: 0.0};
    for (final r in receipts) {
      kgByMaterial[r.materialType] =
          (kgByMaterial[r.materialType] ?? 0) + r.weightGrams / 1000.0;
    }
    return StudentStats(
      totalKg: receipts.fold(0.0, (s, r) => s + r.weightGrams / 1000.0),
      deliveryCount: receipts.length,
      kgByMaterial: kgByMaterial,
    );
  }

  /// Seviye bilgisi: kümülatif kilogram bazlı.
  ({String name, double progress, int level}) computeLevel() {
    final kg = computeStats().totalKg;
    final thresholds = AppConstants.levelThresholdsKg;
    var level = 0;
    for (var i = 0; i < thresholds.length; i++) {
      if (kg >= thresholds[i]) {
        level = i;
      }
    }
    final current = thresholds[level];
    final next = level < thresholds.length - 1
        ? thresholds[level + 1]
        : thresholds.last;
    final progress = next == current
        ? 1.0
        : ((kg - current) / (next - current)).clamp(0.0, 1.0);
    return (
      name: AppConstants.levelNames[level],
      progress: progress,
      level: level + 1,
    );
  }

  /// Yeni kazanılan rozetleri değerlendirir; her yeni rozet için
  /// 'unlockedAt' saklanır ve bildirim oluşturulur.
  Future<List<Achievement>> evaluateAndUnlock() async {
    final stats = computeStats();
    final newly = <Achievement>[];
    for (final def in AchievementCatalog.all) {
      if (_ds.achievements().containsKey(def.id)) {
        continue;
      }
      if (def.check(stats)) {
        final a = Achievement(
          id: def.id,
          title: def.title,
          description: def.description,
          icon: def.icon,
          unlockedAt: DateTime.now(),
        );
        await _ds.achievements().put(a.id, a);
        newly.add(a);
      }
    }
    if (newly.isNotEmpty) {
      // Her yeni rozet için uygulama içi bildirim oluştur.
      for (final a in newly) {
        try {
          await sl<NotificationsRepository>().add(
            title: 'Yeni rozet: ${a.title}',
            message: a.description,
          );
        } catch (e, st) {
          debugPrint('Rozet bildirimi eklenemedi: $e\n$st');
        }
      }
      _bus.notify(DataChangeType.notifications);
      _bus.notify(DataChangeType.receipts);
    }
    return newly;
  }
}
