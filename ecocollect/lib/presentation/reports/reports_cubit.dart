import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../domain/usecases/reports_service.dart';
import '../../data/repositories/collection_repository.dart';

/// Rapor ekranı verisi: haftalık sütun grafiği, malzeme dağılımı,
/// genel toplamlar ve (varsayımsal) karbon tahmini.
class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit() : super(const ReportsState()) {
    _refresh();
    _sub = sl<DataChangeBus>().stream.listen((type) {
      if (type == DataChangeType.collections || type == DataChangeType.rates) {
        _refresh();
      }
    });
  }

  late final StreamSubscription<DataChangeType> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }

  void _refresh() {
    final now = DateTime.now();
    final records = sl<CollectionRepository>()
        .all()
        .where((r) => !r.createdAt.isAfter(now))
        .toList(growable: false);
    final week = ReportsService.currentWeek(records);
    final distribution = ReportsService.distributionByMaterial(records);
    int totalWeight = 0;
    int totalPoints = 0;
    for (final r in records) {
      totalWeight += r.weightGrams;
      totalPoints += r.points;
    }
    emit(
      state.copyWith(
        week: week,
        distribution: distribution,
        totalRecords: records.length,
        totalWeightGrams: totalWeight,
        totalPoints: totalPoints,
        carbonKg: ReportsService.carbonEstimateKg(records),
      ),
    );
  }
}

class ReportsState {
  const ReportsState({
    this.week = const [],
    this.distribution = const {},
    this.totalRecords = 0,
    this.totalWeightGrams = 0,
    this.totalPoints = 0,
    this.carbonKg = 0,
  });

  final List<DaySummary> week;
  final Map<MaterialType, int> distribution;
  final int totalRecords;
  final int totalWeightGrams;
  final int totalPoints;
  final double carbonKg;

  ReportsState copyWith({
    List<DaySummary>? week,
    Map<MaterialType, int>? distribution,
    int? totalRecords,
    int? totalWeightGrams,
    int? totalPoints,
    double? carbonKg,
  }) =>
      ReportsState(
        week: week ?? this.week,
        distribution: distribution ?? this.distribution,
        totalRecords: totalRecords ?? this.totalRecords,
        totalWeightGrams: totalWeightGrams ?? this.totalWeightGrams,
        totalPoints: totalPoints ?? this.totalPoints,
        carbonKg: carbonKg ?? this.carbonKg,
      );
}
