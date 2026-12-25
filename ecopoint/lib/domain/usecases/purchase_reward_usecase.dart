import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/di.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../data/repositories/points_repository.dart';
import '../../data/repositories/rewards_repository.dart';

/// Ödül satın alma sonucu.
class PurchaseOutcome {
  const PurchaseOutcome._({
    required this.success,
    this.newBalance = 0,
    this.orderId = '',
    this.failureReason = '',
  });

  final bool success;

  /// Başarılıysa güncel bakiye.
  final int newBalance;
  final String orderId;

  /// 'insufficient_points' | 'out_of_stock' | 'inactive' | 'not_found' |
  /// 'invalid_quantity' | 'unknown'
  final String failureReason;

  factory PurchaseOutcome.success(int newBalance, String orderId) =>
      PurchaseOutcome._(
        success: true,
        newBalance: newBalance,
        orderId: orderId,
      );

  factory PurchaseOutcome.failure(String reason) =>
      PurchaseOutcome._(success: false, failureReason: reason);
}

/// Ödül satın almayı yürütür.
///
/// Kontroller: miktar → bakiye → stok → aktiflik. Puan düşümü + sipariş
/// kaydı + stok düşümü aynı mantıksal işlemdir; hata durumunda puan bakiyesi
/// ve stok bozulmaz, fonksiyon kontrollü biçimde `failure` döndürür.
class PurchaseRewardUseCase {
  RewardsRepository get _rewards => sl<RewardsRepository>();
  PointsRepository get _points => sl<PointsRepository>();
  NotificationsRepository get _notifications => sl<NotificationsRepository>();

  Future<PurchaseOutcome> execute({
    required String rewardId,
    int quantity = 1,
  }) async {
    if (quantity <= 0) {
      return PurchaseOutcome.failure('invalid_quantity');
    }
    try {
      final reward = _rewards.get(rewardId);
      if (reward == null) {
        return PurchaseOutcome.failure('not_found');
      }
      if (!reward.isActive) {
        return PurchaseOutcome.failure('inactive');
      }
      if (reward.stock < quantity) {
        return PurchaseOutcome.failure('out_of_stock');
      }

      final balance = _points.balance();
      final cost = reward.pointsCost * quantity;
      if (balance < cost) {
        return PurchaseOutcome.failure('insufficient_points');
      }

      final order = await _rewards.purchase(
        reward: reward,
        quantity: quantity,
        description:
            '${reward.name} ödülü alındı ×$quantity · '
            '−${Formatters.point(cost)} puan',
      );

      // Satın alma tamamlandı; bildirim hatası işlemi başarısız göstermez.
      try {
        await _notifications.add(
          title: 'Ödül alındı!',
          message:
              '${reward.name} ×$quantity · '
              '−${Formatters.point(cost)} puan · '
              'Sipariş: ${Formatters.date(order.createdAt)}',
        );
      } catch (e, st) {
        debugPrint('Ödül bildirimi eklenemedi: $e\n$st');
      }

      return PurchaseOutcome.success(balance - cost, order.id);
    } catch (e, st) {
      // Beklenmeyen hata: kontrollü başarısızlık döndür, çökme.
      debugPrint('Ödül satın alma başarısız: $e\n$st');
      return PurchaseOutcome.failure('unknown');
    }
  }
}
