/// Uygulama genelinde kullanılan sabitler (EcoCollect).
abstract final class AppConstants {
  static const String appName = 'EcoCollect';
  static const String appTagline = 'Atıklar değer, doğa gelecek.';

  /// Varsayılan puan oranları (1 kg başına puan).
  /// Ayarlar ekranından değiştirilebilir.
  static const Map<String, double> defaultRatesPerKg = {
    'plastic': 100,
    'paper': 80,
    'cardboard': 60,
    'metal': 120,
    'glass': 50,
  };

  /// Tartım uygulaması sınırları (gram).
  static const int maxWeightGrams = 100000; // 100 kg tek seferde

  /// Tartım hassasiyeti: minimum 50 gram.
  static const int minWeightGrams = 10;

  /// Karbon tasarrufu katsayıları — VARSAYIMSAL tahmin değerleri.
  static const Map<String, double> carbonFactorKgPerKg = {
    'plastic': 1.5,
    'paper': 1.1,
    'cardboard': 0.9,
    'metal': 2.5,
    'glass': 0.6,
  };

  static const String carbonDisclaimer =
      'Karbon tasarrufu değeri varsayımsal katsayılarla yapılan tahmindir.';

  /// JSON yedek dosya adı öneki.
  static const String backupFileNamePrefix = 'ecocollect_backup_';
}
