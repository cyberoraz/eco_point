import 'package:hive_ce/hive.dart';

/// Ödül mağazası ürünü.
class Reward {
  Reward({
    required this.id,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.pointsCost,
    required this.stock,
    required this.category,
    required this.isActive,
  });

  final String id;
  final String name;
  final String description;

  /// assets/images içindeki ürün görselinin yolu.
  final String imagePath;
  final int pointsCost;

  /// Stok adedi. 0 iken satın alınamaz.
  int stock;
  final String category;

  /// Satışa kapalı ürünler buy metorda reddedilir.
  bool isActive;
}

class RewardAdapter extends TypeAdapter<Reward> {
  @override
  final int typeId = 3;

  @override
  Reward read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return Reward(
      id: map[0] as String,
      name: map[1] as String,
      description: map[2] as String,
      imagePath: map[3] as String,
      pointsCost: map[4] as int,
      stock: map[5] as int,
      category: map[6] as String,
      isActive: (map[7] as bool?) ?? true,
    );
  }

  @override
  void write(BinaryWriter writer, Reward obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.imagePath)
      ..writeByte(4)
      ..write(obj.pointsCost)
      ..writeByte(5)
      ..write(obj.stock)
      ..writeByte(6)
      ..write(obj.category)
      ..writeByte(7)
      ..write(obj.isActive);
  }
}
