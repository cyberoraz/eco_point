import 'package:hive_ce/hive.dart';

/// Yerel ödül siparişi.
class RewardOrder {
  RewardOrder({
    required this.id,
    required this.rewardId,
    required this.rewardNameSnapshot,
    required this.pointsSpent,
    required this.quantity,
    required this.createdAt,
    required this.status,
  });

  final String id;
  final String rewardId;

  /// Ürün adının sipariş anındaki kopyası.
  final String rewardNameSnapshot;
  final int pointsSpent;
  final int quantity;
  final DateTime createdAt;

  /// MVP'de satın alma anında tamamlanır.
  final RewardOrderStatus status;
}

enum RewardOrderStatus { completed }

class RewardOrderAdapter extends TypeAdapter<RewardOrder> {
  @override
  final int typeId = 4;

  @override
  RewardOrder read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return RewardOrder(
      id: map[0] as String,
      rewardId: map[1] as String,
      rewardNameSnapshot: map[2] as String,
      pointsSpent: map[3] as int,
      quantity: map[4] as int,
      createdAt: map[5] as DateTime,
      status: RewardOrderStatus.values[map[6] as int],
    );
  }

  @override
  void write(BinaryWriter writer, RewardOrder obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.rewardId)
      ..writeByte(2)
      ..write(obj.rewardNameSnapshot)
      ..writeByte(3)
      ..write(obj.pointsSpent)
      ..writeByte(4)
      ..write(obj.quantity)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.status.index);
  }
}
