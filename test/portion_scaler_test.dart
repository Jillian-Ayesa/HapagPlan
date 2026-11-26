import 'package:flutter_test/flutter_test.dart';
import 'package:hapag_plan/core/utils/portion_scaler.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';

ScaledAmount scale(double q, String unit, int base, int portions) =>
    scaleAmount(q, unit, baseServings: base, portions: portions);

void main() {
  group('scale factor and cost', () {
    test('factor is portions over base servings', () {
      expect(scaleFactor(baseServings: 4, portions: 6), 1.5);
      expect(scaleFactor(baseServings: 4, portions: 2), 0.5);
      expect(scaleFactor(baseServings: 0, portions: 2), 1);
      expect(scaleFactor(baseServings: 4, portions: 0), 1);
    });

    test('cost is per serving times portions', () {
      expect(estimatedCost(costPerServing: 70, portions: 4), 280);
      expect(estimatedCost(costPerServing: 27.5, portions: 3), 82.5);
      expect(estimatedCost(costPerServing: 70, portions: 0), 0);
    });
  });

  group('rounding', () {
    test('grams and millilitres use friendly steps', () {
      expect(scale(250, 'g', 4, 6).label, '375 g');
      expect(scale(250, 'g', 4, 5).label, '315 g'); // 312.5 → 315
      expect(scale(12, 'g', 4, 1).label, '3 g');
      expect(scale(500, 'ml', 4, 5).label, '625 ml');
      expect(scale(400, 'g', 4, 13).label, '1300 g'); // steps of 25
      expect(scale(30, 'ml', 4, 5).label, '40 ml'); // 37.5 → step 5
    });

    test('kilos turn into grams under 1 kg, else quarter kilos', () {
      expect(scale(1, 'kg', 4, 2).label, '500 g');
      expect(scale(1, 'kg', 4, 5).label, '1¼ kg');
      expect(scale(1, 'kg', 4, 6).label, '1½ kg');
      expect(scale(0.5, 'kg', 4, 1).label, '125 g');
    });

    test('cups and spoons snap to ¼ and ⅓ fractions', () {
      expect(scale(0.5, 'cup', 4, 6).label, '¾ cup');
      expect(scale(0.33, 'cup', 4, 4).label, '⅓ cup');
      expect(scale(0.33, 'cup', 4, 8).label, '⅔ cup');
      expect(scale(1, 'cup', 4, 6).label, '1½ cups');
      expect(scale(2, 'tbsp', 4, 5).label, '2½ tbsp');
      expect(scale(0.25, 'tsp', 4, 1).label, '¼ tsp'); // never below ¼
    });

    test('counts round to halves; cloves to whole cloves', () {
      expect(scale(3, 'pcs', 4, 6).label, '4½ pcs');
      expect(scale(1, 'pcs', 4, 1).label, '½ pc');
      expect(scale(1, 'pcs', 4, 4).label, '1 pc');
      expect(scale(10, 'cloves', 4, 5).label, '13 cloves'); // 12.5 → 13
      expect(scale(2, 'cloves', 4, 1).label, '1 clove');
      expect(scale(1, 'bundle', 4, 8).label, '2 bundles');
      expect(scale(1, 'head', 4, 4).label, '1 head');
    });

    test('same portions keeps the written amount', () {
      expect(scale(185, 'g', 4, 4).label, '185 g');
      expect(scale(4, 'pcs', 4, 4).label, '4 pcs');
    });
  });

  test('formatQuantity uses fraction glyphs', () {
    expect(formatQuantity(2), '2');
    expect(formatQuantity(0.5), '½');
    expect(formatQuantity(1.25), '1¼');
    expect(formatQuantity(2 / 3), '⅔');
    expect(formatQuantity(2.4), '2.4');
    expect(formatQuantity(2.999), '3');
  });

  test('every mock ingredient scales to a positive amount', () {
    for (final recipe in mockRecipes) {
      for (final portions in [1, 2, 4, 7, 10]) {
        for (final i in recipe.ingredients) {
          final amount = scale(
            i.quantity,
            i.unit,
            recipe.baseServings,
            portions,
          );
          expect(
            amount.quantity,
            greaterThan(0),
            reason: '${i.name} x$portions',
          );
        }
      }
    }
  });
}
