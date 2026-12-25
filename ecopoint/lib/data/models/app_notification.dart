import 'package:hive_ce/hive.dart';

/// Uygulama içi bildirim (push notification kullanılmaz).
class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;
}

class AppNotificationAdapter extends TypeAdapter<AppNotification> {
  @override
  final int typeId = 6;

  @override
  AppNotification read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return AppNotification(
      id: map[0] as String,
      title: map[1] as String,
      message: map[2] as String,
      createdAt: map[3] as DateTime,
      isRead: (map[4] as bool?) ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, AppNotification obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.message)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.isRead);
  }
}
