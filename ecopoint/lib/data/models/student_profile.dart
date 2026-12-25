import 'package:hive_ce/hive.dart';

/// Öğrenci profili — EcoPoint yerel veritabanında saklanır.
class StudentProfile {
  StudentProfile({
    required this.id,
    required this.fullName,
    required this.schoolName,
    required this.className,
    required this.avatar,
    required this.createdAt,
    this.studentNumber = '',
  });

  String id;
  String fullName;
  String schoolName;
  String className;
  String studentNumber;

  /// assets/images/avatar_*.png yolunu tutar.
  String avatar;
  DateTime createdAt;
}

class StudentProfileAdapter extends TypeAdapter<StudentProfile> {
  @override
  final int typeId = 0;

  @override
  StudentProfile read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    return StudentProfile(
      id: map[0] as String,
      fullName: map[1] as String,
      schoolName: map[2] as String,
      className: map[3] as String,
      avatar: map[4] as String,
      createdAt: map[5] as DateTime,
      studentNumber: (map[6] as String?) ?? '',
    );
  }

  @override
  void write(BinaryWriter writer, StudentProfile obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.fullName)
      ..writeByte(2)
      ..write(obj.schoolName)
      ..writeByte(3)
      ..write(obj.className)
      ..writeByte(4)
      ..write(obj.avatar)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.studentNumber);
  }
}
