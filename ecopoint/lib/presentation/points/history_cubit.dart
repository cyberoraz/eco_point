import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../data/models/point_transaction.dart';
import '../../data/models/reward_order.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/rewards_repository.dart';

/// Puan geçmişi: earn (teslimat) ve spend (ödül) hareketleri, tarih sırası.
class HistoryCubit extends Cubit<List<PointTransaction>> {
  HistoryCubit() : super(const []) {
    _sub = sl<DataChangeBus>().stream.listen((_) => refresh());
    refresh();
  }

  late StreamSubscription<DataChangeType> _sub;

  Future<void> refresh() async {
    emit(sl<PointsRepository>().all());
  }

  /// Hareket için ilişkili ödül siparişini döndürür (spend hareketleri).
  RewardOrder? orderFor(PointTransaction tx) {
    if (tx.type != PointTxType.spend || tx.sourceTransactionId == null) {
      return null;
    }
    return sl<RewardsRepository>()
        .orders()
        .where((o) => o.id == tx.sourceTransactionId)
        .firstOrNull;
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
