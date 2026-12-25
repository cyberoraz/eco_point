import 'package:flutter_test/flutter_test.dart';
import 'package:ecocollect/core/services/points_rule.dart';

void main() {
  group('PointsRule — ortak hesap kuralı (2600 g × 100 = 260 puan)', () {
    test('Temel hesap', () {
      expect(PointsRule.calculate(weightGrams: 2600, pointsPerKg: 100), 260);
    });

    test('Kayan nokta hatalarına dayanıklıdır', () {
      expect(PointsRule.calculate(weightGrams: 2600, pointsPerKg: 100), 260);
      expect(PointsRule.calculate(weightGrams: 4999, pointsPerKg: 100), 500);
      expect(PointsRule.calculate(weightGrams: 999, pointsPerKg: 10), 10);
      expect(PointsRule.calculate(weightGrams: 9999, pointsPerKg: 10), 100);
    });

    test('Tür bazlı örnekler', () {
      // 1500 g × 120 (metal) = 180
      expect(PointsRule.calculate(weightGrams: 1500, pointsPerKg: 120), 180);
      // 800 g × 50 (cam) = 40
      expect(PointsRule.calculate(weightGrams: 800, pointsPerKg: 50), 40);
      // 333 g × 60 (karton) = 19.98 → 20
      expect(PointsRule.calculate(weightGrams: 333, pointsPerKg: 60), 20);
    });

    test('Sıfır veya negatif girdi 0 döndürür', () {
      expect(PointsRule.calculate(weightGrams: 0, pointsPerKg: 100), 0);
      expect(PointsRule.calculate(weightGrams: -5, pointsPerKg: 100), 0);
      expect(PointsRule.calculate(weightGrams: 100, pointsPerKg: -1), 0);
    });

    test('Kesirli puan oranları da çalışır', () {
      expect(PointsRule.calculate(weightGrams: 1200, pointsPerKg: 45.5), 55);
    });
  });
}
