import 'package:flutter/material.dart';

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

  /// Seçim ekranındaki kısa açıklama.
  String get canonicalDescription {
    switch (this) {
      case MaterialType.plastic:
        return 'Şişe, poşet ve plastik kaplar';
      case MaterialType.paper:
        return 'Defter, gazete ve kağıtlar';
      case MaterialType.cardboard:
        return 'Karton kutular ve mukavva';
      case MaterialType.metal:
        return 'Konserve ve alüminyum kutular';
      case MaterialType.glass:
        return 'Cam şişeler ve kavanozlar';
    }
  }

  String get description => tr(canonicalDescription);

  /// Görsel olarak kullanılan image asset yolu.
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

/// Atık türü referans rengi (UI ve grafiklerde kullanılır).
MaterialColor materialColor(MaterialType type) {
  switch (type) {
    case MaterialType.plastic:
      return Colors.blue;
    case MaterialType.paper:
      return Colors.orange;
    case MaterialType.cardboard:
      return Colors.brown;
    case MaterialType.metal:
      return Colors.grey;
    case MaterialType.glass:
      return Colors.teal;
  }
}
