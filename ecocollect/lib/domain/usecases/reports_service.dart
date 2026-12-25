import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/material.dart' hide MaterialType;

import '../../core/constants/app_constants.dart';
import '../../core/qr/material_type.dart';
import '../../data/models/collection_record.dart';

/// Rapor ekranı için hazır topluluk hesaplamaları.
abstract final class ReportsService {
  /// Bugünün teslimat özeti.
  static DaySummary summaryForDay(
    List<CollectionRecord> records,
    DateTime day,
  ) {
    final filtered = records.where((r) => _sameDay(r.createdAt, day));
    final weight = filtered.fold(0, (sum, r) => sum + r.weightGrams);
    final points = filtered.fold(0, (sum, r) => sum + r.points);
    return DaySummary(
      date: day,
      count: filtered.length,
      weightGrams: weight,
      points: points,
    );
  }

  /// Son [days] günün özetleri (en eski → en yeni; bos günler 0'la).
  static List<DaySummary> lastDays(
    List<CollectionRecord> records,
    int days,
  ) {
    final today = DateTime.now();
    final result = <DaySummary>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      result.add(summaryForDay(records, day));
    }
    return result;
  }

  /// Atık türü başına toplam gram — pie chart dağılımı.
  static Map<MaterialType, int> distributionByMaterial(
    List<CollectionRecord> records,
  ) {
    final result = <MaterialType, int>{};
    for (final m in MaterialType.values) {
      result[m] = 0;
    }
    for (final r in records) {
      result[r.materialType] = (result[r.materialType] ?? 0) + r.weightGrams;
    }
    return result;
  }

  /// Varsayımsal karbon tasarrufu tahmini (kg CO₂). Sadece tahmindir.
  static double carbonEstimateKg(List<CollectionRecord> records) {
    var total = 0.0;
    for (final r in records) {
      final factor =
          AppConstants.carbonFactorKgPerKg[r.materialType.id] ?? 1.0;
      total += factor * (r.weightGrams / 1000.0);
    }
    return total;
  }

  /// Haftanın günü özetleri (Pazartesi → Pazar).
  static List<DaySummary> currentWeek(List<CollectionRecord> records) {
    final now = DateTime.now();
    final weekday = now.weekday; // 1 = Pazartesi
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: weekday - 1));
    return List.generate(7, (i) => summaryForDay(records, monday.add(Duration(days: i))));
  }

  static bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

@immutable
class DaySummary {
  const DaySummary({
    required this.date,
    required this.count,
    required this.weightGrams,
    required this.points,
  });

  final DateTime date;
  final int count;
  final int weightGrams;
  final int points;
}
