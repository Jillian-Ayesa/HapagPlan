import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/grocery_merger.dart';
import '../../../core/utils/portion_scaler.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';

/// Rough share of a recipe's cost by section, used to split a meal's
/// approx. cost across its ingredients. Mock stand-in until real prices.
const _costWeight = {
  GroceryCategory.karne: 5.0,
  GroceryCategory.isda: 5.0,
  GroceryCategory.dairy: 2.0,
  GroceryCategory.gulay: 2.0,
  GroceryCategory.pantry: 1.0,
};

/// One unmerged line per ingredient of every planned meal, scaled to the
/// meal's portions, with its share of the meal's approx. cost.
List<GroceryItem> plannedGroceryLines(
  MealPlan plan,
  Recipe? Function(String id) recipeById,
) {
  return [
    for (final meal in plan.meals)
      if (recipeById(meal.recipeId) case final recipe?)
        ..._linesFor(recipe, meal.portions),
  ];
}

List<GroceryItem> _linesFor(Recipe recipe, int portions) {
  final factor = scaleFactor(
    baseServings: recipe.baseServings,
    portions: portions,
  );
  final cost = recipe.estCostFor(portions);
  final totalWeight = recipe.ingredients.fold(
    0.0,
    (sum, i) => sum + _costWeight[i.groceryCategory]!,
  );
  return [
    for (final i in recipe.ingredients)
      GroceryItem(
        id: groceryKey(i.name, i.unit),
        name: i.name,
        quantity: i.quantity * factor,
        unit: i.unit,
        category: i.groceryCategory,
        estCost: totalWeight == 0
            ? 0
            : cost * _costWeight[i.groceryCategory]! / totalWeight,
      ),
  ];
}

/// What the user has ticked and added. Kept apart from the plan so the
/// ticks survive plan changes; they are matched by [GroceryItem.id].
@immutable
class GroceryChecks {
  const GroceryChecks({
    this.bought = const {},
    this.have = const {},
    this.custom = const [],
  });

  final Set<String> bought;
  final Set<String> have;
  final List<GroceryItem> custom;

  GroceryChecks copyWith({
    Set<String>? bought,
    Set<String>? have,
    List<GroceryItem>? custom,
  }) {
    return GroceryChecks(
      bought: bought ?? this.bought,
      have: have ?? this.have,
      custom: custom ?? this.custom,
    );
  }
}

final groceryChecksProvider =
    NotifierProvider<GroceryChecksNotifier, GroceryChecks>(
      GroceryChecksNotifier.new,
    );

class GroceryChecksNotifier extends Notifier<GroceryChecks> {
  @override
  GroceryChecks build() => const GroceryChecks();

  void toggleBought(String id) =>
      state = state.copyWith(bought: _toggle(state.bought, id));

  /// Marking an item as "already have" also clears its bought tick.
  void toggleHave(String id) {
    final have = _toggle(state.have, id);
    state = state.copyWith(
      have: have,
      bought: have.contains(id) ? ({...state.bought}..remove(id)) : null,
    );
  }

  /// Adds the user's own item. Returns its id. A blank name is ignored
  /// and returns null.
  String? addCustom({
    required String name,
    double quantity = 0,
    String unit = '',
    required GroceryCategory category,
    double estCost = 0,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final item = GroceryItem(
      id: groceryKey(trimmed, unit),
      name: trimmed,
      quantity: quantity < 0 ? 0 : quantity,
      unit: unit.trim(),
      category: category,
      estCost: estCost < 0 ? 0 : estCost,
      isCustom: true,
    );
    state = state.copyWith(custom: [...state.custom, item]);
    return item.id;
  }

  /// Removes everything the user added under [id]. Planned amounts with
  /// the same id stay.
  void removeCustom(String id) => state = state.copyWith(
    custom: [
      for (final item in state.custom)
        if (item.id != id) item,
    ],
  );

  /// Puts back items removed with [removeCustom], e.g. for undo.
  void restoreCustom(List<GroceryItem> items) =>
      state = state.copyWith(custom: [...state.custom, ...items]);

  /// Clears every "bought" and "already have" tick. The user's own items
  /// stay.
  void clearTicks() => state = state.copyWith(bought: const {}, have: const {});

  /// Puts back an earlier state, e.g. for undo.
  void restore(GroceryChecks checks) => state = checks;

  Set<String> _toggle(Set<String> set, String id) =>
      set.contains(id) ? ({...set}..remove(id)) : {...set, id};
}

/// The merged list for the active plan plus the user's own items, with
/// their ticks applied.
final groceryListProvider = Provider<List<GroceryItem>>((ref) {
  final plan = ref.watch(mealPlanProvider);
  final checks = ref.watch(groceryChecksProvider);
  final lines = plannedGroceryLines(
    plan,
    (id) => ref.watch(recipeByIdProvider(id)),
  );

  return [
    for (final item in mergeGroceryItems([...lines, ...checks.custom]))
      item.copyWith(
        alreadyHave: checks.have.contains(item.id),
        purchased: checks.bought.contains(item.id),
      ),
  ];
});

/// Counts and the approx. estimate for the list header.
@immutable
class GrocerySummary {
  const GrocerySummary({
    required this.toBuy,
    required this.bought,
    required this.estimate,
  });

  /// Items not marked "already have".
  final int toBuy;
  final int bought;

  /// Approx. PHP for every item not marked "already have".
  final double estimate;

  int get left => toBuy - bought;
}

GrocerySummary summarizeGroceries(List<GroceryItem> items) {
  final needed = items.where((i) => !i.alreadyHave);
  return GrocerySummary(
    toBuy: needed.length,
    bought: needed.where((i) => i.purchased).length,
    estimate: needed.fold(0.0, (sum, i) => sum + i.estCost),
  );
}

final grocerySummaryProvider = Provider<GrocerySummary>(
  (ref) => summarizeGroceries(ref.watch(groceryListProvider)),
);

/// The list as plain text for sharing, grouped by section. Bought items
/// are ticked; "already have" items are listed last.
String groceryListText(List<GroceryItem> items, {required String weekLabel}) {
  final summary = summarizeGroceries(items);
  final buffer = StringBuffer()
    ..writeln('HapagPlan grocery list · $weekLabel')
    ..writeln(
      '${formatApproxPeso(summary.estimate)} · '
      '${summary.left} ${summary.left == 1 ? 'item' : 'items'} left',
    );

  for (final section in GroceryCategory.values) {
    final inSection = sortedForSection(
      items,
      section,
    ).where((i) => !i.alreadyHave).toList();
    if (inSection.isEmpty) continue;
    buffer
      ..writeln()
      ..writeln('${section.label.toUpperCase()} (${section.description})');
    for (final item in inSection) {
      final amount = groceryAmountLabel(item);
      buffer.writeln(
        '${item.purchased ? '[x]' : '[ ]'} ${item.name}'
        '${amount.isEmpty ? '' : ' – $amount'}',
      );
    }
  }

  final have = items.where((i) => i.alreadyHave).map((i) => i.name);
  if (have.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln('Already have: ${have.join(', ')}');
  }
  return buffer.toString().trimRight();
}

/// Items in [section], A to Z.
List<GroceryItem> sortedForSection(
  List<GroceryItem> items,
  GroceryCategory section,
) =>
    items.where((i) => i.category == section).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

/// e.g. `1¼ kg`, `3 pcs`; empty when the item has no amount.
String groceryAmountLabel(GroceryItem item) =>
    item.quantity <= 0 ? '' : ScaledAmount(item.quantity, item.unit).label;
