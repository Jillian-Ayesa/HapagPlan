/// Merges grocery lines into one shopping list: the same ingredient in a
/// compatible unit is summed (g with kg, ml with L), then rounded up to an
/// amount you can buy.
library;

import '../../data/models/models.dart';
import 'portion_scaler.dart';

/// Merge key for an ingredient: its normalised name plus its unit family,
/// e.g. `garlic|clove`, `pork belly|mass`, `coconut milk|volume`.
String groceryKey(String name, String unit) =>
    '${normalizeIngredientName(name)}|${unitFamily(unit)}';

/// Lower case, without a note in brackets and extra spaces, so "Bay leaves
/// (laurel)" and "bay leaves" match.
String normalizeIngredientName(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'\([^)]*\)'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// `mass` for g and kg, `volume` for ml and L, otherwise the unit in its
/// singular form (`cup`, `clove`, `pcs`, `tbsp`). Empty for no unit.
String unitFamily(String unit) {
  final u = _canonicalUnit(unit);
  if (_massUnits.containsKey(u)) return 'mass';
  if (_volumeUnits.containsKey(u)) return 'volume';
  return u;
}

/// Sums [items] that share a [groceryKey] and rounds each total up for
/// shopping. Keeps the first item's name and section, in first-seen
/// order. Costs are added; the result is custom if any part was.
List<GroceryItem> mergeGroceryItems(Iterable<GroceryItem> items) {
  final groups = <String, List<GroceryItem>>{};
  for (final item in items) {
    groups.putIfAbsent(groceryKey(item.name, item.unit), () => []).add(item);
  }

  return [
    for (final MapEntry(key: id, value: group) in groups.entries)
      _mergeGroup(id, group),
  ];
}

GroceryItem _mergeGroup(String id, List<GroceryItem> group) {
  final first = group.first;
  final family = unitFamily(first.unit);
  var total = 0.0;
  var cost = 0.0;
  for (final item in group) {
    total += _toBase(item.quantity, item.unit);
    cost += item.estCost;
  }
  final amount = shoppingAmount(
    total,
    family == 'mass' || family == 'volume'
        ? family
        : _canonicalUnit(first.unit),
  );

  return GroceryItem(
    id: id,
    name: first.name,
    quantity: amount.quantity,
    unit: amount.unit,
    category: first.category,
    estCost: cost,
    isCustom: group.any((i) => i.isCustom),
  );
}

/// Rounds a total up to something you can buy, in the best unit.
/// [unit] is `mass` (total in g), `volume` (total in ml) or a plain unit.
/// - mass / volume: grams or ml in steps of 5 below 1000, else kg or L in
///   quarters (1¼ kg, 1½ L).
/// - cup, tbsp, tsp: the next ¼ or ⅓ fraction.
/// - anything else (pcs, cloves, bundles): whole numbers.
/// Zero stays zero (an item with no amount).
ScaledAmount shoppingAmount(double total, String unit) {
  if (total <= _epsilon) {
    return ScaledAmount(0, switch (unit) {
      'mass' => 'g',
      'volume' => 'ml',
      _ => unit,
    });
  }
  switch (unit) {
    case 'mass' || 'volume':
      final (small, big) = unit == 'mass' ? ('g', 'kg') : ('ml', 'L');
      if (total < 1000 - _epsilon) {
        final step = total < 10 ? 1.0 : 5.0;
        final q = _ceilTo(total, step);
        // 998 g rounds up to 1000 g: show it as 1 kg.
        return q >= 1000 ? ScaledAmount(1, big) : ScaledAmount(q, small);
      }
      return ScaledAmount(_ceilTo(total / 1000, 0.25), big);
    case 'cup' || 'tbsp' || 'tsp':
      final q = _ceilKitchenFraction(total);
      return ScaledAmount(q, pluralUnit(unit, q));
    default:
      final q = _ceilTo(total, 1);
      return ScaledAmount(q, pluralUnit(unit, q));
  }
}

const _epsilon = 1e-6;

const _massUnits = {'g': 1.0, 'kg': 1000.0};
const _volumeUnits = {'ml': 1.0, 'l': 1000.0};

const _unitAliases = {
  'gram': 'g',
  'grams': 'g',
  'kilo': 'kg',
  'kilos': 'kg',
  'millilitre': 'ml',
  'milliliter': 'ml',
  'millilitres': 'ml',
  'milliliters': 'ml',
  'litre': 'l',
  'liter': 'l',
  'litres': 'l',
  'liters': 'l',
  'cups': 'cup',
  'cloves': 'clove',
  'heads': 'head',
  'bundles': 'bundle',
  'packs': 'pack',
  'pc': 'pcs',
  'piece': 'pcs',
  'pieces': 'pcs',
};

String _canonicalUnit(String unit) {
  final u = unit.trim().toLowerCase();
  return _unitAliases[u] ?? u;
}

/// [quantity] in grams or ml for mass and volume units, else as given.
double _toBase(double quantity, String unit) {
  final u = _canonicalUnit(unit);
  return quantity * (_massUnits[u] ?? _volumeUnits[u] ?? 1);
}

/// Rounds up to a multiple of [step], ignoring float noise (3.0000001 → 3).
double _ceilTo(double value, double step) =>
    ((value - _epsilon) / step).ceil() * step;

const _kitchenFractions = [0.0, 0.25, 1 / 3, 0.5, 2 / 3, 0.75, 1.0];

double _ceilKitchenFraction(double value) {
  final whole = value.floor();
  final part = value - whole;
  if (part < _epsilon) return whole.toDouble();
  final next = _kitchenFractions.firstWhere((f) => f >= part - _epsilon);
  return whole + next;
}
