import 'package:hive_ce/hive.dart';

import '../../core/qr/material_type.dart';

/// Atık türü başına puan/kilogram oranı; Ayarlar'dan değiştirilir.
class MaterialRate {
  MaterialRate({
    required this.materialType,
    required this.pointsPerKg,
    required this.isActive,
  });

  final MaterialType materialType;

  /// Puan oranları 100g hassasiyet tablosu olabilir; double desteklenir.
  double pointsPerKg;
  bool isActive;
}

class MaterialRateAdapter extends TypeAdapter<MaterialRate> {
  @override
  final int typeId = 2;

  @override
  MaterialRate read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return MaterialRate(
      materialType: MaterialType.values[map[0] as int],
      pointsPerKg: (map[1] as num).toDouble(),
      isActive: (map[2] as bool?) ?? true,
    );
  }

  @override
  void write(BinaryWriter writer, MaterialRate obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.materialType.index)
      ..writeByte(1)
      ..write(obj.pointsPerKg)
      ..writeByte(2)
      ..write(obj.isActive);
  }
}
