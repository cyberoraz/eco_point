import 'package:hive_ce/hive.dart';

import '../../core/qr/material_type.dart';

/// Teslimat kaydı (EcoCollect local storage'unda tutulur).
class CollectionRecord {
  CollectionRecord({
    required this.transactionId,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.materialType,
    required this.weightGrams,
    required this.points,
    required this.collectorId,
    required this.createdAt,
  });

  final String transactionId;
  final String studentId;
  final String studentName;
  final String className;
  final MaterialType materialType;

  /// Tam sayı gram (2,6 kg = 2600).
  final int weightGrams;
  final int points;
  final String collectorId;
  final DateTime createdAt;
}

class CollectionRecordAdapter extends TypeAdapter<CollectionRecord> {
  @override
  final int typeId = 1;

  @override
  CollectionRecord read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return CollectionRecord(
      transactionId: map[0] as String,
      studentId: map[1] as String,
      studentName: map[2] as String,
      className: map[3] as String,
      materialType: MaterialType.values[map[4] as int],
      weightGrams: map[5] as int,
      points: map[6] as int,
      collectorId: (map[7] as String?) ?? '',
      createdAt: map[8] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, CollectionRecord obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.transactionId)
      ..writeByte(1)
      ..write(obj.studentId)
      ..writeByte(2)
      ..write(obj.studentName)
      ..writeByte(3)
      ..write(obj.className)
      ..writeByte(4)
      ..write(obj.materialType.index)
      ..writeByte(5)
      ..write(obj.weightGrams)
      ..writeByte(6)
      ..write(obj.points)
      ..writeByte(7)
      ..write(obj.collectorId)
      ..writeByte(8)
      ..write(obj.createdAt);
  }
}
