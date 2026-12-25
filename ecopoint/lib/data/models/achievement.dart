import 'package:hive_ce/hive.dart';

/// Kazanılan başarı (rozet).
class Achievement {
  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlockedAt,
  });

  final String id;
  final String title;
  final String description;

  /// assets/images/badge_*.png
  final String icon;
  final DateTime unlockedAt;
}

class AchievementAdapter extends TypeAdapter<Achievement> {
  @override
  final int typeId = 5;

  @override
  Achievement read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return Achievement(
      id: map[0] as String,
      title: map[1] as String,
      description: map[2] as String,
      icon: map[3] as String,
      unlockedAt: map[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, Achievement obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.icon)
      ..writeByte(4)
      ..write(obj.unlockedAt);
  }
}
