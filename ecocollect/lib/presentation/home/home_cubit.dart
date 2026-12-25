import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../data/models/collection_record.dart';
import '../../data/repositories/collection_repository.dart';

/// Ana sayfa özeti: bugün/hafta toplamları, haftalık günlük dağılım ve
/// son kayıtlar.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit() : super(const HomeState()) {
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

  void _refresh() {
    final records = sl<CollectionRepository>().all();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: now.weekday - 1));

    int todayWeight = 0;
    int todayPoints = 0;
    int todayCount = 0;
    int weekWeight = 0;
    int weekPoints = 0;
    int weekCount = 0;
    final weekDaily = List<int>.filled(7, 0);

    for (final r in records) {
      final day = DateTime(
        r.createdAt.year,
        r.createdAt.month,
        r.createdAt.day,
      );
      // Gelecekteki tarihli kayıtlar bugünün/haftanın toplamına girmez.
      if (day.isAfter(today)) {
        continue;
      }
      final isToday = day == today;
      final isWeek = !day.isBefore(monday);
      if (isToday) {
        todayWeight += r.weightGrams;
        todayPoints += r.points;
        todayCount++;
      }
      if (isWeek) {
        weekWeight += r.weightGrams;
        weekPoints += r.points;
        weekCount++;
        final idx = day.difference(monday).inDays;
        if (idx >= 0 && idx < 7) {
          weekDaily[idx] += r.weightGrams;
        }
      }
    }

    emit(
      state.copyWith(
        todayCount: todayCount,
        todayWeightGrams: todayWeight,
        todayPoints: todayPoints,
        weekCount: weekCount,
        weekWeightGrams: weekWeight,
        weekPoints: weekPoints,
        weekDailyGrams: List.unmodifiable(weekDaily),
        recent: records.take(8).toList(growable: false),
      ),
    );
  }
}

class HomeState {
  const HomeState({
    this.todayCount = 0,
    this.todayWeightGrams = 0,
    this.todayPoints = 0,
    this.weekCount = 0,
    this.weekWeightGrams = 0,
    this.weekPoints = 0,
    this.weekDailyGrams = const [0, 0, 0, 0, 0, 0, 0],
    this.recent = const [],
  });

  final int todayCount;
  final int todayWeightGrams;
  final int todayPoints;
  final int weekCount;
  final int weekWeightGrams;
  final int weekPoints;

  /// Pazartesi..Pazar günlük toplam ağırlıklar (gram).
  final List<int> weekDailyGrams;
  final List<CollectionRecord> recent;

  HomeState copyWith({
    int? todayCount,
    int? todayWeightGrams,
    int? todayPoints,
    int? weekCount,
    int? weekWeightGrams,
    int? weekPoints,
    List<int>? weekDailyGrams,
    List<CollectionRecord>? recent,
  }) => HomeState(
    todayCount: todayCount ?? this.todayCount,
    todayWeightGrams: todayWeightGrams ?? this.todayWeightGrams,
    todayPoints: todayPoints ?? this.todayPoints,
    weekCount: weekCount ?? this.weekCount,
    weekWeightGrams: weekWeightGrams ?? this.weekWeightGrams,
    weekPoints: weekPoints ?? this.weekPoints,
    weekDailyGrams: weekDailyGrams ?? this.weekDailyGrams,
    recent: recent ?? this.recent,
  );
}
