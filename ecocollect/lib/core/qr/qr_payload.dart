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

/// Teslimat sonucu QR kodu. EcoCollect üretir, EcoPoint okur.
///
/// Örnek içerik:
/// ```json
/// {
///   "version":1,
///   "type":"collection_receipt",
///   "transactionId":"uuid",
///   "studentId":"uuid",
///   "materialType":"plastic",
///   "weightGrams":2600,
///   "points":260,
///   "createdAt":"2026-10-23T12:00:00Z"
/// }
/// ```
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

  @override
  String get type => 'collection_receipt';
}
