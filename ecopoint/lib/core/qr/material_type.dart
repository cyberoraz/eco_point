import '../l10n/app_strings.dart';

/// Atık türleri — EcoPoint ve EcoCollect'de aynı ID'ler kullanılır.
///
/// QR veri formatındaki `materialType` alanı [id] değerini taşır.
enum MaterialType {
  plastic,
  paper,
  cardboard,
  metal,
  glass;

  String get id {
    switch (this) {
      case MaterialType.plastic:
        return 'plastic';
      case MaterialType.paper:
        return 'paper';
      case MaterialType.cardboard:
        return 'cardboard';
      case MaterialType.metal:
        return 'metal';
      case MaterialType.glass:
        return 'glass';
    }
  }

  String get canonicalLabel {
    switch (this) {
      case MaterialType.plastic:
        return 'Plastik';
      case MaterialType.paper:
        return 'Kâğıt';
      case MaterialType.cardboard:
        return 'Karton';
      case MaterialType.metal:
        return 'Metal';
      case MaterialType.glass:
        return 'Cam';
    }
  }

  String get label => tr(canonicalLabel);

  /// Görsel olarak kullanılan emoji (asset dosyası adıyla aynı).
  String get emojiAsset {
    switch (this) {
      case MaterialType.plastic:
        return 'assets/images/material_plastic.png';
      case MaterialType.paper:
        return 'assets/images/material_paper.png';
      case MaterialType.cardboard:
        return 'assets/images/material_cardboard.png';
      case MaterialType.metal:
        return 'assets/images/material_metal.png';
      case MaterialType.glass:
        return 'assets/images/material_glass.png';
    }
  }

  static MaterialType fromId(String id) {
    for (final v in MaterialType.values) {
      if (v.id == id) {
        return v;
      }
    }
    throw ArgumentError.value(id, 'id', 'Bilinmeyen atık türü');
  }

  static bool isValidId(String id) =>
      MaterialType.values.any((v) => v.id == id);
}
