import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../datasources/local_data_source.dart';
import '../models/point_transaction.dart';
import '../models/reward.dart';
import '../models/reward_order.dart';
import 'points_repository.dart';

/// Ödül kataloğu ve siparişler (catalog tipodaki yazım düzeltildi).
///
/// Satın alma mantıksal işlem: stok düşümü + sipariş kaydı + puan harcanma
/// hareketi burada birlikte yapılır. Kontroller çağıran tarafın (use case)
/// sorumluluğundadır; bu sınıf herhangi bir adım başarısız olursa yazılan
/// tüm kayıtları geri alır.
class RewardsRepository {
  RewardsRepository(this._bus);

  final DataChangeBus _bus;
  LocalDataSource get _ds => sl<LocalDataSource>();

  List<Reward> catalog() {
    final list = _ds.rewardsBox().values.toList()
      ..sort((a, b) => a.pointsCost.compareTo(b.pointsCost));
    return list;
  }

  Reward? get(String id) => _ds.rewardsBox().get(id);

  List<RewardOrder> orders() {
    final list = _ds.rewardOrders().values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Satın alma işlemini uygular. Bakiye ve stok kontrolü yapılmış olmalı.
  /// Hata durumunda puan hareketi, sipariş kaydı ve stok değişikliği geri
  /// alınır; hata yeniden fırlatılır (use case kontrollü `failure` döndürür).
  Future<RewardOrder> purchase({
    required Reward reward,
    required int quantity,
    required String description,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Pozitif olmalı');
    }
    if (reward.stock < quantity) {
      throw StateError('Yetersiz stok: ${reward.id}');
    }
    final pointsCost = reward.pointsCost * quantity;
    if (pointsCost <= 0) {
      throw StateError('Geçersiz ödül puanı: ${reward.pointsCost}');
    }

    final pointsRepo = sl<PointsRepository>();
    final order = RewardOrder(
      id: const Uuid().v4(),
      rewardId: reward.id,
      rewardNameSnapshot: reward.name,
      pointsSpent: pointsCost,
      quantity: quantity,
      createdAt: DateTime.now(),
      status: RewardOrderStatus.completed,
    );

    final previousStock = reward.stock;
    final wasActive = reward.isActive;
    PointTransaction? spendTx;
    var orderWritten = false;
    var rewardWritten = false;

    try {
      // 1) Puan harcama hareketi (bakiye bu hareketten türetilir).
      spendTx = await pointsRepo.add(
        type: PointTxType.spend,
        points: pointsCost,
        description: description,
        sourceTransactionId: order.id,
      );

      // 2) Sipariş kaydı.
      await _ds.rewardOrders().put(order.id, order);
      orderWritten = true;

      // 3) Stok düşümü.
      reward.stock = previousStock - quantity;
      if (reward.stock <= 0) {
        reward.isActive = false;
      }
      await _ds.rewardsBox().put(reward.id, reward);
      rewardWritten = true;
    } catch (e, st) {
      debugPrint('Ödül satın alma geri alınıyor: $e\n$st');
      try {
        reward.stock = previousStock;
        reward.isActive = wasActive;
        if (rewardWritten) {
          await _ds.rewardsBox().put(reward.id, reward);
        }
        if (orderWritten) {
          await _ds.rewardOrders().delete(order.id);
        }
        if (spendTx != null) {
          await pointsRepo.remove(spendTx.id);
        }
      } catch (rollbackError, rollbackSt) {
        debugPrint('Geri alma hatası: $rollbackError\n$rollbackSt');
      }
      rethrow;
    }

    _bus.notify(DataChangeType.rewards);
    _bus.notify(DataChangeType.points);
    return order;
  }
}
