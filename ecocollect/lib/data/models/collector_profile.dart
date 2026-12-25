import 'package:hive_ce/hive.dart';

/// Görevli profili — EcoCollect yerel veritabanında saklanır.
///
/// NOT: MVP'de bu giriş gerçek bir kimlik doğrulama değildir; sağlanan
/// profil yalnızca yerel cihazda saklanan bir çalışma kimliğidir.
class CollectorProfile {
  CollectorProfile({
    required this.id,
    required this.fullName,
    required this.collectionPoint,
    required this.createdAt,
  });

  String id;
  String fullName;
  String collectionPoint;
  DateTime createdAt;
}

class CollectorProfileAdapter extends TypeAdapter<CollectorProfile> {
  @override
  final int typeId = 0;

  @override
  CollectorProfile read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return CollectorProfile(
      id: map[0] as String,
      fullName: map[1] as String,
      collectionPoint: map[2] as String,
      createdAt: map[3] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, CollectorProfile obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.fullName)
      ..writeByte(2)
      ..write(obj.collectionPoint)
      ..writeByte(3)
      ..write(obj.createdAt);
  }
}
