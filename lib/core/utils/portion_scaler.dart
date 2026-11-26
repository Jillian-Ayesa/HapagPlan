/// Pure helpers for scaling a recipe to a number of portions: ingredient
/// amounts rounded to kitchen-friendly values, and the approx. cost.
library;

/// An ingredient amount ready to show, e.g. `1½ cups` or `750 g`.
class ScaledAmount {
  const ScaledAmount(this.quantity, this.unit);

  final double quantity;
  final String unit;

  /// e.g. `1½ cups`, `250 g`, `3 pcs`.
  String get label {
    final number = formatQuantity(quantity);
    return unit.isEmpty ? number : '$number $unit';
  }

  @override
  bool operator ==(Object other) =>
      other is ScaledAmount && other.quantity == quantity && other.unit == unit;

  @override
  int get hashCode => Object.hash(quantity, unit);

  @override
  String toString() => 'ScaledAmount($label)';
}

/// How much to multiply a recipe written for [baseServings] by to make
/// [portions]. Invalid input (zero or negative) gives 1, so amounts are
/// shown as written.
double scaleFactor({required int baseServings, required int portions}) {
  if (baseServings <= 0 || portions <= 0) return 1;
  return portions / baseServings;
}

/// Approx. cost in PHP for [portions]: cost per serving × portions.
/// Always show the result as "approx. ₱".
double estimatedCost({required double costPerServing, required int portions}) =>
    portions <= 0 ? 0 : costPerServing * portions;

/// Scales [quantity] of [unit] from [baseServings] to [portions] and rounds
/// it to a value you could measure in a kitchen.
ScaledAmount scaleAmount(
  double quantity,
  String unit, {
  required int baseServings,
  required int portions,
}) {
  final factor = scaleFactor(baseServings: baseServings, portions: portions);
  return roundAmount(quantity * factor, unit);
}

/// Rounds a raw amount to a kitchen-friendly value and unit:
/// - g and ml: whole numbers below 10, steps of 5 up to 1000, then 25.
/// - kg below 1 becomes grams; otherwise quarter kilos.
/// - cup, tbsp and tsp: the nearest ¼ or ⅓ fraction, at least ¼.
/// - cloves: whole cloves, at least 1.
/// - other counts (pcs, head, bundle): the nearest ½, at least ½.
/// Plural units follow the amount (1 cup, 2 cups; 1 clove, 3 cloves).
ScaledAmount roundAmount(double value, String unit) {
  final u = unit.trim().toLowerCase();
  if (value <= 0) return ScaledAmount(0, pluralUnit(u, 0));

  switch (u) {
    case 'g' || 'ml':
      return ScaledAmount(_roundMetric(value), u);
    case 'kg':
      if (value < 1) return ScaledAmount(_roundMetric(value * 1000), 'g');
      return ScaledAmount(_roundTo(value, 0.25), 'kg');
    case 'cup' || 'cups' || 'tbsp' || 'tsp':
      final q = _roundToKitchenFraction(value);
      return ScaledAmount(q, pluralUnit(u, q));
    case 'clove' || 'cloves':
      final q = value.round().clamp(1, 1 << 31).toDouble();
      return ScaledAmount(q, pluralUnit(u, q));
    default:
      final q = _roundTo(value, 0.5).clamp(0.5, double.infinity).toDouble();
      return ScaledAmount(q, pluralUnit(u, q));
  }
}

/// Formats a quantity with fraction glyphs: `2`, `½`, `1¼`, `⅔`, `2.4`.
String formatQuantity(double value) {
  final whole = value.floor();
  final fraction = value - whole;
  for (final (amount, glyph) in _glyphs) {
    if ((fraction - amount).abs() < 0.01) {
      return whole == 0 ? glyph : '$whole$glyph';
    }
  }
  if (fraction < 0.01) return '$whole';
  if (fraction > 0.99) return '${whole + 1}';
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

const _glyphs = [
  (0.25, '¼'),
  (1 / 3, '⅓'),
  (0.5, '½'),
  (2 / 3, '⅔'),
  (0.75, '¾'),
];

/// Allowed fractional parts for cups and spoons.
const _kitchenFractions = [0.0, 0.25, 1 / 3, 0.5, 2 / 3, 0.75, 1.0];

double _roundToKitchenFraction(double value) {
  final whole = value.floor();
  final part = value - whole;
  var best = _kitchenFractions.first;
  for (final f in _kitchenFractions) {
    if ((part - f).abs() < (part - best).abs()) best = f;
  }
  final rounded = whole + best;
  return rounded < 0.25 ? 0.25 : rounded;
}

double _roundMetric(double value) {
  // Steps of 5 keep written amounts like 185 g as they are.
  final step = value < 10
      ? 1.0
      : value < 1000
      ? 5.0
      : 25.0;
  final rounded = _roundTo(value, step);
  return rounded < 1 ? 1 : rounded;
}

double _roundTo(double value, double step) => (value / step).round() * step;

/// [unit] in the form that matches [quantity]: 1 cup, 2 cups; 1 clove,
/// 3 cloves; 1 pc, 2 pcs. Units without a plural (g, tbsp) stay as they are.
String pluralUnit(String unit, double quantity) {
  final many = quantity > 1;
  return switch (unit) {
    'cup' || 'cups' => many ? 'cups' : 'cup',
    'clove' || 'cloves' => many ? 'cloves' : 'clove',
    'head' || 'heads' => many ? 'heads' : 'head',
    'bundle' || 'bundles' => many ? 'bundles' : 'bundle',
    'pack' || 'packs' => many ? 'packs' : 'pack',
    'pc' || 'pcs' => many ? 'pcs' : 'pc',
    _ => unit,
  };
}
