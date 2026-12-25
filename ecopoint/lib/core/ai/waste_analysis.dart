import 'dart:convert';

/// Fotoğraf üzerindeki bir nesnenin normalize edilmiş (0..1) konum kutusu.
class WasteBox {
  const WasteBox({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  /// Sol üst köşenin görsel genişliğine oranı (0..1).
  final double x;

  /// Sol üst köşenin görsel yüksekliğine oranı (0..1).
  final double y;

  /// Kutunun görsel genişliğine oranı (0..1).
  final double width;

  /// Kutunun görsel yüksekliğine oranı (0..1).
  final double height;

  double get left => x.clamp(0.0, 1.0);
  double get top => y.clamp(0.0, 1.0);
  double get right => (x + width).clamp(0.0, 1.0);
  double get bottom => (y + height).clamp(0.0, 1.0);

  /// Görsel üzerinde anlamlı bir alan kaplıyor mu?
  bool get isUsable => right - left >= 0.02 && bottom - top >= 0.02;

  /// AI yanıtındaki `box` alanını tolere ederek ayrıştırır.
  /// Desteklenen biçimler: `{x, y, w, h}`, `{left, top, width, height}`, `[x, y, w, h]`.
  static WasteBox? tryParse(dynamic raw) {
    if (raw == null) return null;
    double? x, y, w, h;
    if (raw is Map) {
      x = _toDouble(raw['x'] ?? raw['left']);
      y = _toDouble(raw['y'] ?? raw['top']);
      w = _toDouble(raw['w'] ?? raw['width']);
      h = _toDouble(raw['h'] ?? raw['height']);
    } else if (raw is List && raw.length == 4) {
      x = _toDouble(raw[0]);
      y = _toDouble(raw[1]);
      w = _toDouble(raw[2]);
      h = _toDouble(raw[3]);
    }
    if (x == null || y == null || w == null || h == null) return null;
    final box = WasteBox(x: x, y: y, width: w, height: h);
    return box.isUsable ? box : null;
  }
}

/// AI'nın fotoğrafta tespit ettiği tek bir atık nesnesi.
class WasteItem {
  const WasteItem({
    required this.name,
    required this.material,
    required this.decompositionYears,
    required this.damageScore,
    required this.damage,
    required this.advice,
    this.box,
  });

  /// Nesnenin adı (AI yanıtındaki dilde).
  final String name;

  /// Ana malzeme (plastik, kâğıt, cam...).
  final String material;

  /// Doğada yok olma süresi (yıl). 1'den küçükse ay olarak gösterilir.
  final double decompositionYears;

  /// Çevresel zarar puanı: 1 (çok az) – 10 (çok yüksek).
  final int damageScore;

  /// Nesnenin verdiği zararın kısa açıklaması.
  final String damage;

  /// Doğru geri dönüşüm/bertaraf önerisi.
  final String advice;

  /// Fotoğraf üzerindeki yaklaşık konum (AI vermediyse null).
  final WasteBox? box;

  static WasteItem? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final name = _asString(
      raw['name'] ?? raw['object'] ?? raw['object_name'] ?? raw['title'],
    ).trim();
    if (name.isEmpty) return null;

    final yearsRaw = _toDouble(
      raw['decomposition_years'] ??
          raw['decompositionYears'] ??
          raw['decomposition_time_years'] ??
          raw['decomposition_time'] ??
          raw['years'],
    );
    final scoreRaw = _toDouble(
      raw['damage_score'] ??
          raw['damageScore'] ??
          raw['harm_score'] ??
          raw['damage_level'],
    );

    return WasteItem(
      name: name,
      material: _asString(
        raw['material'] ?? raw['material_type'] ?? raw['type'],
      ).trim(),
      decompositionYears: yearsRaw == null
          ? 1.0
          : yearsRaw.clamp(0.05, 1000000.0).toDouble(),
      damageScore: scoreRaw == null ? 5 : scoreRaw.round().clamp(1, 10),
      damage: _asString(
        raw['damage'] ??
            raw['environmental_damage'] ??
            raw['harm'] ??
            raw['damage_description'],
      ).trim(),
      advice: _asString(
        raw['advice'] ?? raw['recommendation'] ?? raw['solution'] ?? raw['tip'],
      ).trim(),
      box: WasteBox.tryParse(raw['box'] ?? raw['bbox'] ?? raw['bounding_box']),
    );
  }
}

/// Bir fotoğrafın AI analiz sonucu: özet + tespit edilen atıklar.
class WasteAnalysis {
  const WasteAnalysis({required this.summary, required this.items});

  final String summary;
  final List<WasteItem> items;

  /// Tek yanıtta gösterilecek en fazla nesne sayısı.
  static const int maxItems = 5;

  bool get isEmpty => items.isEmpty;

  /// AI'dan gelen ham metni (JSON, kod bloğu içine alınmış JSON veya
  /// çevresinde açıklama bulunan JSON) ayrıştırır.
  ///
  /// Geçerli bir sonuç yoksa [FormatException] fırlatır.
  factory WasteAnalysis.fromAiJson(String raw) {
    final decoded = _decodeJson(raw);
    if (decoded == null) {
      throw const FormatException('AI yanıtı geçerli bir JSON değil.');
    }

    if (decoded is List) {
      return WasteAnalysis(summary: '', items: _parseItems(decoded));
    }

    final Map<String, dynamic> map;
    if (decoded is Map<String, dynamic>) {
      map = decoded;
    } else if (decoded is Map) {
      map = Map<String, dynamic>.from(decoded);
    } else {
      throw const FormatException('AI yanıtı beklenen biçimde değil.');
    }

    final rawItems =
        map['objects'] ?? map['items'] ?? map['waste_items'] ?? map['wastes'];
    final summary = _asString(map['summary'] ?? map['ozet'] ?? map['özet'])
        .trim();

    if (rawItems == null && summary.isEmpty) {
      throw const FormatException('AI yanıtında özet veya nesne listesi yok.');
    }

    final items = rawItems is List ? _parseItems(rawItems) : <WasteItem>[];
    return WasteAnalysis(summary: summary, items: items);
  }

  static List<WasteItem> _parseItems(List<dynamic> rawItems) {
    final items = <WasteItem>[];
    for (final raw in rawItems) {
      final item = WasteItem.tryParse(raw);
      if (item != null) {
        items.add(item);
        if (items.length >= maxItems) break;
      }
    }
    return List.unmodifiable(items);
  }

  static dynamic _decodeJson(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return null;

    // ```json ... ``` veya ``` ... ``` bloğunu temizle.
    text = text
        .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();

    try {
      return jsonDecode(text);
    } catch (_) {
      // Aşağıda gövde içinden JSON parçası çıkarmayı deneyeceğiz.
    }

    for (final pair in const [('{', '}'), ('[', ']')]) {
      final start = text.indexOf(pair.$1);
      final end = text.lastIndexOf(pair.$2);
      if (start >= 0 && end > start) {
        try {
          return jsonDecode(text.substring(start, end + 1));
        } catch (_) {
          // Sıradaki biçimi dene.
        }
      }
    }
    return null;
  }
}

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final normalized = value.replaceAll(' ', '');
    final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(normalized);
    if (match != null) {
      return double.tryParse(match.group(0)!.replaceAll(',', '.'));
    }
  }
  return null;
}

String _asString(dynamic value) {
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  return '';
}
