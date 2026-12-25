import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../data/models/collection_record.dart';
import '../../data/repositories/collection_repository.dart';

enum HistoryRange { today, sevenDays, all }

/// Geçmiş ekranı: tarih aralığı + malzeme + öğrenci adı filtresi.
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit() : super(const HistoryState()) {
    _refresh();
    _sub = sl<DataChangeBus>().stream.listen((type) {
      if (type == DataChangeType.collections) {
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

  void setRange(HistoryRange range) {
    emit(state.copyWith(range: range));
    _refresh();
  }

  void setMaterial(MaterialType? material) {
    emit(state.copyWith(materialFilter: material, clearMaterial: material == null));
    _refresh();
  }

  void setStudentQuery(String query) {
    emit(state.copyWith(studentQuery: query));
    _refresh();
  }

  void _refresh() {
    var records = sl<CollectionRepository>().all();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (state.range) {
      case HistoryRange.today:
        records = records
            .where(
              (r) => DateTime(r.createdAt.year, r.createdAt.month, r.createdAt.day)
                      .isAtSameMomentAs(today),
            )
            .toList();
      case HistoryRange.sevenDays:
        final weekStart = today.subtract(const Duration(days: 6));
        records = records.where((r) {
          final day = DateTime(r.createdAt.year, r.createdAt.month, r.createdAt.day);
          return !day.isBefore(weekStart) && !day.isAfter(today);
        }).toList();
      case HistoryRange.all:
        break;
    }

    if (state.materialFilter != null) {
      records = records
          .where((r) => r.materialType == state.materialFilter)
          .toList();
    }

    final query = state.studentQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      records = records
          .where(
            (r) =>
                r.studentName.toLowerCase().contains(query) ||
                r.studentId.toLowerCase().contains(query),
          )
          .toList();
    }

    // Günlük toplamlar (kaynak liste zaten yeni→eski sıralı).
    final daily = <DateTime, int>{};
    for (final r in records) {
      final day =
          DateTime(r.createdAt.year, r.createdAt.month, r.createdAt.day);
      daily[day] = (daily[day] ?? 0) + r.weightGrams;
    }

    emit(
      state.copyWith(
        records: List.unmodifiable(records),
        dailyTotalsGrams: daily,
      ),
    );
  }
}

class HistoryState {
  const HistoryState({
    this.range = HistoryRange.today,
    this.materialFilter,
    this.studentQuery = '',
    this.records = const [],
    this.dailyTotalsGrams = const {},
  });

  final HistoryRange range;
  final MaterialType? materialFilter;
  final String studentQuery;
  final List<CollectionRecord> records;
  final Map<DateTime, int> dailyTotalsGrams;

  HistoryState copyWith({
    HistoryRange? range,
    MaterialType? materialFilter,
    bool clearMaterial = false,
    String? studentQuery,
    List<CollectionRecord>? records,
    Map<DateTime, int>? dailyTotalsGrams,
  }) =>
      HistoryState(
        range: range ?? this.range,
        materialFilter:
            clearMaterial ? null : (materialFilter ?? this.materialFilter),
        studentQuery: studentQuery ?? this.studentQuery,
        records: records ?? this.records,
        dailyTotalsGrams: dailyTotalsGrams ?? this.dailyTotalsGrams,
      );
}
