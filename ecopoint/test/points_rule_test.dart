import 'package:flutter_test/flutter_test.dart';
import 'package:ecopoint/core/services/points_rule.dart';

void main() {
  group('PointsRule — iki uygulaması da aynı hesap kuralını kullanır', () {
    test('2600 g × 100 puan/kg = 260 puan', () {
      expect(PointsRule.calculate(weightGrams: 2600, pointsPerKg: 100), 260);
    });

    test('Kayan nokta hatalarına dayanıklıdır', () {
      // 2600 * 100 / 1000 = 260.00000000000003 olabilir; yine de 260.
      expect(PointsRule.calculate(weightGrams: 2600, pointsPerKg: 100), 260);
      // 4999.99999...1000
      expect(PointsRule.calculate(weightGrams: 4999, pointsPerKg: 100), 500);
      // 999 * 10 / 1000 = 9.99 → 10
      expect(PointsRule.calculate(weightGrams: 999, pointsPerKg: 10), 10);
      // 9999 * 10 / 1000 = 99.99 → 100
      expect(PointsRule.calculate(weightGrams: 9999, pointsPerKg: 10), 100);
    });

    test('Basit yuvarlama örnekleri', () {
      // 1500 g × 120 (metal) = 180
      expect(PointsRule.calculate(weightGrams: 1500, pointsPerKg: 120), 180);
      // 800 g × 50 (cam) = 40
      expect(PointsRule.calculate(weightGrams: 800, pointsPerKg: 50), 40);
      // 333 g × 60 = 19.98 → 20
      expect(PointsRule.calculate(weightGrams: 333, pointsPerKg: 60), 20);
    });

    test('Sıfır veya negatif girdi 0 döndürür (hata atmadan savunur)', () {
      expect(PointsRule.calculate(weightGrams: 0, pointsPerKg: 100), 0);
      expect(PointsRule.calculate(weightGrams: -5, pointsPerKg: 100), 0);
      expect(PointsRule.calculate(weightGrams: 100, pointsPerKg: -1), 0);
    });

    test('Kesirli puan oranları da çalışır', () {
      // 1200 g × 45.5 = 54.6 → 55
      expect(PointsRule.calculate(weightGrams: 1200, pointsPerKg: 45.5), 55);
    });
  });
}
