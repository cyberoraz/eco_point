import 'material_type.dart';

/// QR kod verisinin doğrulama hataları.
class QrPayloadException implements Exception {
  QrPayloadException(this.message, {this.unsupported = false});

  /// Kullanıcıya gösterilecek anlaşılır hata mesajı.
  final String message;

  /// QR biçimi tanınsa (desteklenmeyen tür) true.
  final bool unsupported;

  @override
  String toString() => 'QrPayloadException: $message';
}

/// İki uygulamanın da ortak kullandığı QR yükü taban sınıfı.
abstract class QrPayload {
  QrPayload({required this.version});

  final int version;

  String get type;
}

/// Öğrenci kimlik QR kodu. EcoPoint üretir, EcoCollect okur.
///
/// Örnek içerik:
/// ```json
/// {"version":1,"type":"student","studentId":"uuid","name":"Elif Yılmaz","className":"5-A"}
/// ```
class StudentQrPayload extends QrPayload {
  StudentQrPayload({
    required super.version,
    required this.studentId,
    required this.name,
    required this.className,
  });

  final String studentId;
  final String name;
  final String className;

  @override
  String get type => 'student';
}

/// Otomat makbuzundaki tek bir malzeme kalemi.
class ReceiptLine {
  const ReceiptLine({
    required this.materialType,
    required this.weightGrams,
    required this.points,
  });

  final MaterialType materialType;
  final int weightGrams;
  final int points;
}

/// Teslimat sonucu QR kodu. EcoCollect/otomat üretir, EcoPoint okur.
///
/// Sürüm 1 tek malzeme, sürüm 2 çok kalemli otomat makbuzudur. Sürüm 2
/// öğrenci kimliği taşımaz; makbuzu okutan öğrenci puanı alır.
class CollectionReceiptQrPayload extends QrPayload {
  CollectionReceiptQrPayload({
    required super.version,
    required this.transactionId,
    required this.studentId,
    required this.materialType,
    required this.weightGrams,
    required this.points,
    required this.createdAt,
    this.pointsPerKg,
    this.items,
  });

  final String transactionId;
  final String studentId;
  final MaterialType materialType;

  /// Ağırlık tam sayı GRAM olarak saklanır (2,6 kg = 2600 g).
  final int weightGrams;

  /// Kazanılan puan, tam sayı (yuvarlama kuralı [PointsRule] içinde).
  final int points;
  final DateTime createdAt;

  /// Makbuzun üretildiği andaki puan oranı (puan/kg). Eski QR'larda null
  /// olabilir; bu durumda varsayılan oranlarla doğrulanır.
  final double? pointsPerKg;

  /// Sürüm 2 otomat makbuzunda malzeme kalemleri; sürüm 1'de null.
  final List<ReceiptLine>? items;

  bool get isMultiItem => items != null && items!.isNotEmpty;

  @override
  String get type => 'collection_receipt';
}
