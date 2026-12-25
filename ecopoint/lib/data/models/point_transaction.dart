import 'package:hive_ce/hive.dart';

/// Puan hareketi türü.
enum PointTxType { earn, spend }

/// Puan bakiyesi tek başına saklanmaz; [PointTransaction] hareketlerinden
/// türetilir (earn − spend).
class PointTransaction {
  PointTransaction({
    required this.id,
    required this.type,
    required this.points,
    required this.description,
    required this.createdAt,
    this.sourceTransactionId,
  });

  /// UUID.
  final String id;

  /// Teslimat veya sipariş işleminin UUID'si (tekilleştirme kontrolü için).
  final String? sourceTransactionId;
  final PointTxType type;

  /// Kazanılan veya harcanan puan (her zaman pozitif; yönü [type] belirler).
  final int points;
  final String description;
  final DateTime createdAt;
}

class PointTransactionAdapter extends TypeAdapter<PointTransaction> {
  @override
  final int typeId = 2;

  @override
  PointTransaction read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return PointTransaction(
      id: map[0] as String,
      sourceTransactionId: map[1] as String?,
      type: PointTxType.values[map[2] as int],
      points: map[3] as int,
      description: map[4] as String,
      createdAt: map[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, PointTransaction obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.sourceTransactionId)
      ..writeByte(2)
      ..write(obj.type.index)
      ..writeByte(3)
      ..write(obj.points)
      ..writeByte(4)
      ..write(obj.description)
      ..writeByte(5)
      ..write(obj.createdAt);
  }
}
