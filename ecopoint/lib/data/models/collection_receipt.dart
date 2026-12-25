import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../core/qr/material_type.dart';

/// Otomat makbuzundaki tek bir atık satırı.
class CollectionReceiptItem {
  const CollectionReceiptItem({
    required this.materialType,
    required this.weightGrams,
    required this.points,
  });

  final MaterialType materialType;
  final int weightGrams;
  final int points;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'm': materialType.index,
    'g': weightGrams,
    'p': points,
  };

  static CollectionReceiptItem? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    final m = raw['m'];
    final g = raw['g'];
    final p = raw['p'];
    if (m is! int || g is! int || p is! int) return null;
    if (m < 0 || m >= MaterialType.values.length) return null;
    return CollectionReceiptItem(
      materialType: MaterialType.values[m],
      weightGrams: g,
      points: p,
    );
  }
}

/// EcoCollect'den QR ile alınan teslimat belgesi.
///
/// ÖNEMLİ sınırlama (MVP): EcoPoint, QR içeriğinin gerçekten yetkili bir
/// EcoCollect uygulaması tarafından üretildiğini kesin olarak doğrulayamaz.
/// Doğrulama QR formatı, öğrenci eşleşmesi, işlem ID'si ve tekilleştirme
/// kontrolleriyle sınırlıdır (README'de açıklanır).
class CollectionReceipt {
  CollectionReceipt({
    required this.transactionId,
    required this.studentId,
    required this.materialType,
    required this.weightGrams,
    required this.points,
    required this.collectorId,
    required this.collectionPoint,
    required this.createdAt,
    required this.importedAt,
    this.items,
  });

  final String transactionId;
  final String studentId;
  final MaterialType materialType;

  /// Tam sayı gram (2,6 kg = 2600).
  final int weightGrams;
  final int points;

  /// QR formatı görevli bilgisi taşımaz; MVP'de boş kalır.
  final String collectorId;
  final String collectionPoint;

  /// Teslimatın EcoCollect tarafından kaydedilme zamanı.
  final DateTime createdAt;

  /// QR'in EcoPoint'e aktarıldığı zaman.
  final DateTime importedAt;

  /// Otomat makbuzlarında kalem listesi; eski tek kalemli kayıtlarda null.
  final List<CollectionReceiptItem>? items;

  bool get isMultiItem => items != null && items!.isNotEmpty;
}

class CollectionReceiptAdapter extends TypeAdapter<CollectionReceipt> {
  @override
  final int typeId = 1;

  @override
  CollectionReceipt read(BinaryReader reader) {
    final n = reader.readByte();
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      map[reader.readByte()] = reader.read();
    }
    final rawItems = map[9];
    List<CollectionReceiptItem>? items;
    dynamic decodedItems = rawItems;
    if (rawItems is String && rawItems.isNotEmpty) {
      try {
        decodedItems = jsonDecode(rawItems);
      } catch (_) {
        decodedItems = null;
      }
    }
    if (decodedItems is List) {
      final parsed = decodedItems
          .map(CollectionReceiptItem.fromMap)
          .whereType<CollectionReceiptItem>()
          .toList(growable: false);
      if (parsed.isNotEmpty) items = parsed;
    }
    return CollectionReceipt(
      transactionId: map[0] as String,
      studentId: map[1] as String,
      materialType: MaterialType.values[map[2] as int],
      weightGrams: map[3] as int,
      points: map[4] as int,
      collectorId: (map[5] as String?) ?? '',
      collectionPoint: (map[6] as String?) ?? '',
      createdAt: map[7] as DateTime,
      importedAt: map[8] as DateTime,
      items: items,
    );
  }

  @override
  void write(BinaryWriter writer, CollectionReceipt obj) {
    final hasItems = obj.isMultiItem;
    writer
      ..writeByte(hasItems ? 10 : 9)
      ..writeByte(0)
      ..write(obj.transactionId)
      ..writeByte(1)
      ..write(obj.studentId)
      ..writeByte(2)
      ..write(obj.materialType.index)
      ..writeByte(3)
      ..write(obj.weightGrams)
      ..writeByte(4)
      ..write(obj.points)
      ..writeByte(5)
      ..write(obj.collectorId)
      ..writeByte(6)
      ..write(obj.collectionPoint)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.importedAt);
    if (hasItems) {
      writer
        ..writeByte(9)
        ..write(
          jsonEncode(obj.items!.map((e) => e.toMap()).toList(growable: false)),
        );
    }
  }
}
