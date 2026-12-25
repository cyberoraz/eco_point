/// Uygulama genelinde kullanılan sabitler.
abstract final class AppConstants {
  static const String appName = 'EcoPoint';
  static const String appTagline = 'Küçük adımlar, büyük değişimler.';
  static const String appDesc =
      'Topladığın atıklar puanına dönüşür, '
      'puanlarınla okul eşyalarına sahip ol!';

  /// QR içerik uzunluk sınırı.
  static const int maxQrLength = 5000;

  /// Haftalık teslimat hedefi (kg).
  static const int weeklyGoalKg = 5;

  /// Seviyeler kümülatif teslim edilen kilograma göre ilerler.
  /// Son değer maksimum seviyedir.
  static const List<int> levelThresholdsKg = [0, 5, 15, 30, 50, 75, 100];

  static const List<String> levelNames = [
    'Fidan',
    'Yaprak',
    'Sürgün',
    'Ağaç',
    'Orman',
    'Yaşam Bahçesi',
    'Dünya Kahramanı',
  ];

  /// Karbon tasarrufu katsayıları — VARSAYIMSAL değerlerdir;
  /// ölçüm değil, basit tahmin için kullanılır (README'de de açıklanır).
  static const Map<String, double> carbonFactorKgPerKg = {
    'plastic': 1.5,
    'paper': 1.1,
    'cardboard': 0.9,
    'metal': 2.5,
    'glass': 0.6,
  };

  /// Varsayılan puan oranları (1 kg başına puan). EcoCollect ile aynıdır.
  /// QR makbuz doğrulamasında oran taşımadığı durumlarda da kullanılır.
  static const Map<String, double> defaultRatesPerKg = {
    'plastic': 100,
    'paper': 80,
    'cardboard': 60,
    'metal': 120,
    'glass': 50,
  };

  static const String carbonDisclaimer =
      'Karbon tasarrufu değeri varsayımsal katsayılarla yapılan tahmindir.';
}
