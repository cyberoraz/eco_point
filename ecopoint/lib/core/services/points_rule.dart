/// İki uygulamada da birebir aynı olan puan hesaplama kuralı.
///
/// ```text
/// earnedPoints = weightGrams × pointsPerKg / 1000
/// ```
///
/// Yuvarlama kuralı: Sonuç en yakın tam sayıya yuvarlanır (`round`).
/// Kayan nokta hatalarını azaltmak için:
/// - Ağırlık her zaman tam sayı **gram** olarak tutulur (2,6 kg = 2600 g).
/// - Puan her zaman tam sayı olarak saklanır.
///
/// Örnek: 2600 g plastik × 100 puan/kg = 260 puan.
abstract final class PointsRule {
  static int calculate({
    required int weightGrams,
    required double pointsPerKg,
  }) {
    // Sonsuz/NaN oran veya taşacak kadar büyük çarpım puan üretmez.
    if (weightGrams <= 0 || !pointsPerKg.isFinite || pointsPerKg <= 0) {
      return 0;
    }
    final raw = weightGrams * pointsPerKg / 1000.0;
    if (!raw.isFinite) {
      return 0;
    }
    return raw.round();
  }
}
