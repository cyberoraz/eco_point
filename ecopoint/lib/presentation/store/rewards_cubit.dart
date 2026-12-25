import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../data/models/reward.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/rewards_repository.dart';

class RewardsState {
  const RewardsState({
    required this.loading,
    required this.balance,
    required this.catalog,
    required this.orders,
  });

  final bool loading;
  final int balance;
  final List<Reward> catalog;
  final int orders;

  static const initial = RewardsState(
    loading: true,
    balance: 0,
    catalog: [],
    orders: 0,
  );
}

/// Ödül mağazası state.
class RewardsCubit extends Cubit<RewardsState> {
  RewardsCubit() : super(RewardsState.initial) {
    _sub = sl<DataChangeBus>().stream.listen((_) => refresh());
    refresh();
  }

  late StreamSubscription<DataChangeType> _sub;

  Future<void> refresh() async {
    final repo = sl<RewardsRepository>();
    emit(
      RewardsState(
        loading: false,
        balance: sl<PointsRepository>().balance(),
        catalog: repo.catalog(),
        orders: repo.orders().length,
      ),
    );
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
