import 'dart:convert';

import '../l10n/app_strings.dart';
import 'material_type.dart';
import 'qr_payload.dart';

/// EcoPoint ve EcoCollect'de **birebir aynı** mantıkla çalışan
/// QR kodu çözümleyici ve üretici.
///
/// Kurallar:
/// - version alanı zorunlu ve bilinen sürüm olmalı (1 veya 2).
/// - type alanı zorunlu; `student` veya `collection_receipt` olmalı.
/// - Sürüm 1 tek malzemeli, sürüm 2 çok kalemli otomat makbuzudur.
/// - Benzersiz kimlik alanları zorunlu ve boş olamaz.
/// - Negatif ağırlık veya puan kabul edilmez.
/// - Bilinmeyen sürümler ve bozuk JSON reddedilir.
/// - Aşırı uzun QR içeriği reddedilir (5000 karakter sınırı).
class QrCodec {
  QrCodec._();

  static const int supportedVersion = 2;

  /// Eski tek kalemli makbuzlar hâlâ okunabilir.
  static const int minSupportedVersion = 1;

  /// Aşırı büyük içerikleri hızlıca reddetmek için üst sınır.
  static const int maxContentLength = 5000;

  // ---------------------------------------------------------------------------
  // Encode
  // ---------------------------------------------------------------------------

  /// Öğrenci QR içeriğini üretir (tipik uzunluğu ~150 karakter).
  static String encodeStudent(StudentQrPayload payload) {
    _assertStudent(payload);
    return jsonEncode(<String, dynamic>{
      'version': payload.version,
      'type': 'student',
      'studentId': payload.studentId,
      'name': payload.name,
      'className': payload.className,
    });
  }

  /// Teslimat sonucu QR içeriğini üretir.
  static String encodeCollectionReceipt(CollectionReceiptQrPayload payload) {
    _assertReceipt(payload);
    return jsonEncode(<String, dynamic>{
      'version': payload.version,
      'type': 'collection_receipt',
      'transactionId': payload.transactionId,
      'studentId': payload.studentId,
      'materialType': payload.materialType.id,
      'weightGrams': payload.weightGrams,
      'points': payload.points,
      if (payload.pointsPerKg != null) 'pointsPerKg': payload.pointsPerKg,
      'createdAt': payload.createdAt.toUtc().toIso8601String(),
    });
  }

  /// Otomat makbuzu (çok kalemli, öğrencisiz) QR içeriğini üretir.
  static String encodeMultiItemReceipt(CollectionReceiptQrPayload payload) {
    if (payload.items == null || payload.items!.isEmpty) {
      throw ArgumentError('items boş olamaz');
    }
    final total = payload.items!.fold<int>(0, (s, i) => s + i.points);
    if (total != payload.points) {
      throw ArgumentError('points kalem toplamıyla eşleşmeli');
    }
    return jsonEncode(<String, dynamic>{
      'version': 2,
      'type': 'collection_receipt',
      'transactionId': payload.transactionId,
      'points': payload.points,
      'createdAt': payload.createdAt.toUtc().toIso8601String(),
      'items': payload.items!
          .map(
            (i) => <String, dynamic>{
              'materialType': i.materialType.id,
              'weightGrams': i.weightGrams,
              'points': i.points,
            },
          )
          .toList(),
    });
  }

  // ---------------------------------------------------------------------------
  // Decode
  // ---------------------------------------------------------------------------

  /// Ham QR metnini ayrıştırır ve doğrular. Hata durumunda
  /// [QrPayloadException] fırlatır.
  static QrPayload decode(String raw) {
    if (raw.trim().isEmpty) {
      throw QrPayloadException(tr('QR kodu boş.'));
    }
    if (raw.length > maxContentLength) {
      throw QrPayloadException(tr('QR içeriği çok uzun.'));
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw QrPayloadException(tr('QR kodu bozuk veya tanınamadı.'));
    }

    if (decoded is! Map<String, dynamic>) {
      throw QrPayloadException(tr('QR kodu bozuk veya tanınamadı.'));
    }

    final int version = _readVersion(decoded);
    if (version < minSupportedVersion || version > supportedVersion) {
      throw QrPayloadException(
        tr('Bilinmeyen QR sürümü (v{sürüm}).', {'sürüm': '$version'}),
        unsupported: true,
      );
    }

    final String type = _readStringField(decoded, 'type', maxLength: 64);

    switch (type) {
      case 'student':
        if (version != 1) {
          throw QrPayloadException(
            tr('Desteklenmeyen QR türü: {tür}.', {'tür': type}),
            unsupported: true,
          );
        }
        return _decodeStudent(decoded, version);
      case 'collection_receipt':
        return _decodeCollectionReceipt(decoded, version);
      default:
        throw QrPayloadException(
          tr('Desteklenmeyen QR türü: {tür}.', {'tür': type}),
          unsupported: true,
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Yardımcılar
  // ---------------------------------------------------------------------------

  static int _readVersion(Map<String, dynamic> json) {
    final dynamic v = json['version'];
    if (v is int) {
      return v;
    }
    if (v is num && v is double && v == v.truncateToDouble()) {
      return v.toInt();
    }
    throw QrPayloadException(tr('QR kodu bozuk: version alanı geçersiz.'));
  }

  static String _readStringField(
    Map<String, dynamic> json,
    String field, {
    int maxLength = 256,
    bool requiredField = true,
  }) {
    final dynamic value = json[field];
    if (value is String) {
      if (requiredField && value.trim().isEmpty) {
        throw QrPayloadException(
          tr('QR kodu bozuk: {field} alanı boş olamaz.', {'field': field}),
        );
      }
      if (value.length > maxLength) {
        throw QrPayloadException(
          tr('QR kodu bozuk: {field} alanı çok uzun.', {'field': field}),
        );
      }
      return value.trim();
    }
    if (!requiredField && (value == null)) {
      return '';
    }
    throw QrPayloadException(
      tr('QR kodu bozuk: {field} alanı geçersiz.', {'field': field}),
    );
  }

  static int _readIntField(
    Map<String, dynamic> json,
    String field, {
    required bool positive,
  }) {
    final dynamic value = json[field];
    int asInt;
    if (value is int) {
      asInt = value;
    } else if (value is num) {
      // JSON'da 2600.0 gibi bir değer gelirse tamsayı ise kabul et.
      if (value == value.truncateToDouble()) {
        asInt = value.toInt();
      } else {
        throw QrPayloadException(
          tr('QR kodu bozuk: {field} tam sayı olmalı.', {'field': field}),
        );
      }
    } else {
      throw QrPayloadException(
        tr('QR kodu bozuk: {field} alanı geçersiz.', {'field': field}),
      );
    }
    if (positive && asInt <= 0) {
      throw QrPayloadException(
        tr('QR kodu bozuk: {field} sıfır veya negatif olamaz.', {
          'field': field,
        }),
      );
    }
    return asInt;
  }

  static StudentQrPayload _decodeStudent(
    Map<String, dynamic> json,
    int version,
  ) {
    final studentId = _readStringField(json, 'studentId', maxLength: 64);
    final name = _readStringField(json, 'name', maxLength: 64);
    final className = _readStringField(json, 'className', maxLength: 16);
    return StudentQrPayload(
      version: version,
      studentId: studentId,
      name: name,
      className: className,
    );
  }

  static CollectionReceiptQrPayload _decodeCollectionReceipt(
    Map<String, dynamic> json,
    int version,
  ) {
    if (version == 2) {
      return _decodeMultiItemReceipt(json);
    }
    final transactionId = _readStringField(
      json,
      'transactionId',
      maxLength: 64,
    );
    final studentId = _readStringField(json, 'studentId', maxLength: 64);
    final materialRaw = _readStringField(json, 'materialType', maxLength: 32);
    final MaterialType materialType;
    try {
      materialType = MaterialType.fromId(materialRaw);
    } on ArgumentError {
      throw QrPayloadException(
        tr('Desteklenmeyen atık türü: {ham tür}.', {'ham tür': materialRaw}),
        unsupported: true,
      );
    }

    final weightGrams = _readIntField(json, 'weightGrams', positive: true);
    final points = _readIntField(json, 'points', positive: false);
    if (points < 0) {
      throw QrPayloadException(tr('QR kodu bozuk: points negatif olamaz.'));
    }

    final createdAtRaw = _readStringField(json, 'createdAt', maxLength: 64);
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw QrPayloadException(tr('QR kodu bozuk: createdAt alanı geçersiz.'));
    }

    double? pointsPerKg;
    final dynamic rateRaw = json['pointsPerKg'];
    if (rateRaw != null) {
      if (rateRaw is! num) {
        throw QrPayloadException(tr('QR kodu bozuk: pointsPerKg geçersiz.'));
      }
      final rate = rateRaw.toDouble();
      if (!rate.isFinite || rate <= 0) {
        throw QrPayloadException(tr('QR kodu bozuk: pointsPerKg geçersiz.'));
      }
      pointsPerKg = rate;
    }

    return CollectionReceiptQrPayload(
      version: version,
      transactionId: transactionId,
      studentId: studentId,
      materialType: materialType,
      weightGrams: weightGrams,
      points: points,
      createdAt: createdAt,
      pointsPerKg: pointsPerKg,
    );
  }

  static CollectionReceiptQrPayload _decodeMultiItemReceipt(
    Map<String, dynamic> json,
  ) {
    final transactionId = _readStringField(
      json,
      'transactionId',
      maxLength: 64,
    );
    final totalPoints = _readIntField(json, 'points', positive: true);

    final createdAtRaw = _readStringField(json, 'createdAt', maxLength: 64);
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw QrPayloadException(tr('QR kodu bozuk: createdAt alanı geçersiz.'));
    }

    final dynamic rawItems = json['items'];
    if (rawItems is! List || rawItems.isEmpty || rawItems.length > 20) {
      throw QrPayloadException(tr('QR kodu bozuk: items alanı geçersiz.'));
    }

    final items = <ReceiptLine>[];
    var totalGrams = 0;
    var computedPoints = 0;
    for (final dynamic raw in rawItems) {
      if (raw is! Map<String, dynamic>) {
        throw QrPayloadException(tr('QR kodu bozuk: items alanı geçersiz.'));
      }
      final materialRaw = _readStringField(raw, 'materialType', maxLength: 32);
      final MaterialType materialType;
      try {
        materialType = MaterialType.fromId(materialRaw);
      } on ArgumentError {
        throw QrPayloadException(
          tr('Desteklenmeyen atık türü: {ham tür}.', {'ham tür': materialRaw}),
          unsupported: true,
        );
      }
      final weightGrams = _readIntField(raw, 'weightGrams', positive: true);
      final linePoints = _readIntField(raw, 'points', positive: true);
      items.add(
        ReceiptLine(
          materialType: materialType,
          weightGrams: weightGrams,
          points: linePoints,
        ),
      );
      totalGrams += weightGrams;
      computedPoints += linePoints;
    }

    if (computedPoints != totalPoints) {
      throw QrPayloadException(
        tr('QR kodu bozuk: points kalem toplamıyla eşleşmiyor.'),
      );
    }

    return CollectionReceiptQrPayload(
      version: 2,
      transactionId: transactionId,
      studentId: '',
      materialType: items.first.materialType,
      weightGrams: totalGrams,
      points: totalPoints,
      createdAt: createdAt,
      items: List<ReceiptLine>.unmodifiable(items),
    );
  }

  static void _assertStudent(StudentQrPayload payload) {
    if (payload.studentId.trim().isEmpty) {
      throw ArgumentError('studentId boş olamaz');
    }
    if (payload.name.trim().isEmpty) {
      throw ArgumentError('name boş olamaz');
    }
  }

  static void _assertReceipt(CollectionReceiptQrPayload payload) {
    if (payload.transactionId.trim().isEmpty) {
      throw ArgumentError('transactionId boş olamaz');
    }
    if (payload.weightGrams <= 0) {
      throw ArgumentError('weightGrams pozitif olmalı');
    }
    if (payload.points < 0) {
      throw ArgumentError('points negatif olamaz');
    }
    final rate = payload.pointsPerKg;
    if (rate != null && (!rate.isFinite || rate <= 0)) {
      throw ArgumentError('pointsPerKg pozitif ve sonlu olmalı');
    }
  }
}
