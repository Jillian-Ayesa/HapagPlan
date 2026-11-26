import 'package:flutter_test/flutter_test.dart';
import 'package:hapag_plan/core/utils/grocery_merger.dart';
import 'package:hapag_plan/data/models/models.dart';

GroceryItem line(
  String name,
  double quantity,
  String unit, {
  double cost = 0,
  bool custom = false,
  GroceryCategory category = GroceryCategory.gulay,
}) => GroceryItem(
  id: groceryKey(name, unit),
  name: name,
  quantity: quantity,
  unit: unit,
  category: category,
  estCost: cost,
  isCustom: custom,
);

String labelOf(GroceryItem i) =>
    '${i.quantity == i.quantity.roundToDouble() ? i.quantity.toInt() : i.quantity} ${i.unit}';

void main() {
  group('keys', () {
    test('names ignore case, brackets and spaces', () {
      expect(normalizeIngredientName('  Bay leaves (laurel) '), 'bay leaves');
      expect(groceryKey('Garlic', 'cloves'), groceryKey('garlic', 'clove'));
    });

    test('g and kg share a family, as do ml and L', () {
      expect(unitFamily('g'), 'mass');
      expect(unitFamily('KG'), 'mass');
      expect(unitFamily('ml'), 'volume');
      expect(unitFamily('L'), 'volume');
      expect(unitFamily('litres'), 'volume');
      expect(unitFamily('cups'), 'cup');
      expect(unitFamily('pieces'), 'pcs');
    });
  });

  group('merging', () {
    test('sums grams and kilos into the best unit', () {
      final merged = mergeGroceryItems([
        line('Pork belly', 750, 'g'),
        line('Pork belly (liempo)', 0.5, 'kg'),
      ]);
      expect(merged, hasLength(1));
      expect(merged.single.quantity, 1.25);
      expect(merged.single.unit, 'kg');
      expect(merged.single.name, 'Pork belly'); // first name kept

      final small = mergeGroceryItems([
        line('Ginger', 30, 'g'),
        line('Ginger', 0.02, 'kg'),
      ]).single;
      expect((small.quantity, small.unit), (50.0, 'g'));
    });

    test('sums ml and litres', () {
      final milk = mergeGroceryItems([
        line('Coconut milk', 400, 'ml'),
        line('Coconut milk', 1, 'L'),
      ]).single;
      expect((milk.quantity, milk.unit), (1.5, 'L')); // 1.4 L rounds up

      final small = mergeGroceryItems([
        line('Evaporated milk', 185, 'ml'),
        line('Evaporated milk', 185, 'ml'),
      ]).single;
      expect((small.quantity, small.unit), (370.0, 'ml'));
    });

    test('just under a kilo shows as 1 kg', () {
      final m = mergeGroceryItems([line('Squash', 998, 'g')]).single;
      expect((m.quantity, m.unit), (1.0, 'kg'));
    });

    test('keeps incompatible units apart', () {
      final merged = mergeGroceryItems([
        line('Garlic', 10, 'cloves'),
        line('Garlic', 1, 'head'),
        line('Garlic', 6, 'clove'),
      ]);
      expect(merged.map(labelOf), ['16 cloves', '1 head']);
    });

    test('rounds up for shopping', () {
      expect(
        labelOf(mergeGroceryItems([line('Eggplant', 2.5, 'pcs')]).single),
        '3 pcs',
      );
      final vinegar = mergeGroceryItems([
        line('Vinegar', 0.33, 'cup'),
        line('Vinegar', 0.33, 'cups'),
      ]).single;
      expect(vinegar.quantity, closeTo(2 / 3, 0.001));
      expect(vinegar.unit, 'cup');
      final oil = mergeGroceryItems([
        line('Oil', 1, 'cup'),
        line('Oil', 1.1, 'cup'),
      ]).single;
      expect((oil.quantity, oil.unit), (2.25, 'cups'));
      // Float noise doesn't add a whole item: 0.1 + 0.2 + 2.7 = 3.
      final eggs = mergeGroceryItems([
        line('Eggs', 0.1, 'pcs'),
        line('Eggs', 0.2, 'pcs'),
        line('Eggs', 2.7, 'pcs'),
      ]).single;
      expect(eggs.quantity, 3);
    });

    test('adds costs, keeps order and marks custom parts', () {
      final merged = mergeGroceryItems([
        line('Onion', 1, 'pcs', cost: 10),
        line('Tomatoes', 2, 'pcs', cost: 8),
        line('Onion', 2, 'pcs', cost: 15, custom: true),
      ]);
      expect(merged.map((i) => i.name), ['Onion', 'Tomatoes']);
      expect(merged.first.estCost, 25);
      expect(merged.first.isCustom, isTrue);
      expect(merged.last.isCustom, isFalse);
    });

    test('one piece is "1 pc"', () {
      final radish = mergeGroceryItems([line('Radish', 0.6, 'pcs')]).single;
      expect((radish.quantity, radish.unit), (1.0, 'pc'));
    });

    test('an item with no amount stays at zero', () {
      final salt = mergeGroceryItems([line('Salt', 0, '')]).single;
      expect(salt.quantity, 0);
    });
  });
}
