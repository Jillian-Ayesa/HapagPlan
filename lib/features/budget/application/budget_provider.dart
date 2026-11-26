import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/mock/mock_budget.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../../planner/application/meal_suggestions.dart';

/// A planned meal with its recipe and approx. cost in PHP.
typedef MealCost = ({PlannedMeal meal, Recipe recipe, double cost});

/// The plan's meals with their costs, most expensive first. Ties keep the
/// week's order. Meals whose recipe is missing are skipped.
List<MealCost> mealCosts(
  MealPlan plan,
  Recipe? Function(String id) recipeById,
) {
  int order(PlannedMeal m) => m.day.index * 10 + m.mealType.index;
  return [
    for (final meal in plan.meals)
      if (recipeById(meal.recipeId) case final recipe?)
        (meal: meal, recipe: recipe, cost: recipe.estCostFor(meal.portions)),
  ]..sort((a, b) {
    final byCost = b.cost.compareTo(a.cost);
    return byCost != 0 ? byCost : order(a.meal) - order(b.meal);
  });
}

final plannedMealCostsProvider = Provider<List<MealCost>>((ref) {
  final plan = ref.watch(mealPlanProvider);
  return mealCosts(plan, (id) => ref.watch(recipeByIdProvider(id)));
});

/// One week's estimated total, for the history chart.
@immutable
class WeekEstimate {
  const WeekEstimate({
    required this.weekStart,
    required this.total,
    this.isCurrent = false,
  });

  /// Monday of the week.
  final DateTime weekStart;
  final double total;
  final bool isCurrent;
}

/// [past] totals (oldest first) for the weeks before [currentWeekStart],
/// then the current week's [currentTotal].
List<WeekEstimate> weekEstimates({
  required DateTime currentWeekStart,
  required double currentTotal,
  required List<double> past,
}) {
  DateTime weeksBack(int weeks) => DateTime(
    currentWeekStart.year,
    currentWeekStart.month,
    currentWeekStart.day - 7 * weeks,
  );
  return [
    for (var i = 0; i < past.length; i++)
      WeekEstimate(weekStart: weeksBack(past.length - i), total: past[i]),
    WeekEstimate(
      weekStart: currentWeekStart,
      total: currentTotal,
      isCurrent: true,
    ),
  ];
}

/// The last four weeks, oldest first: three mock weeks and this week's plan.
final weeklyEstimatesProvider = Provider<List<WeekEstimate>>((ref) {
  return weekEstimates(
    currentWeekStart: ref.watch(mealPlanProvider).weekStartDate,
    currentTotal: ref.watch(mealPlanEstCostProvider),
    past: mockPastWeekEstimates,
  );
});

/// A suggested replacement that lowers a meal's cost.
@immutable
class CheaperSwap {
  const CheaperSwap({
    required this.meal,
    required this.current,
    required this.replacement,
  });

  final PlannedMeal meal;
  final Recipe current;
  final Recipe replacement;

  double get currentCost => current.estCostFor(meal.portions);
  double get newCost => replacement.estCostFor(meal.portions);
  double get saving => currentCost - newCost;
}

/// Mock stand-in for the AI: for each unlocked meal, the allergen-safe
/// recipe for the same meal type that costs less and sits closest to the
/// per-meal target. Recipes already in the plan, or already suggested, are
/// skipped. Biggest savings first, at most [limit].
List<CheaperSwap> cheaperSwaps({
  required MealPlan plan,
  required List<Recipe> safe,
  required Recipe? Function(String id) recipeById,
  List<DietTag> dietTags = const [],
  int limit = 3,
}) {
  final used = {for (final m in plan.meals) m.recipeId};
  final target = plan.perMealTarget;
  final swaps = <CheaperSwap>[];

  for (final item in mealCosts(plan, recipeById)) {
    if (item.meal.isLocked) continue;
    final ranked = rankForSlot(
      safe: safe,
      mealType: item.meal.mealType,
      portions: item.meal.portions,
      target: target,
      dietTags: dietTags,
    );
    for (final recipe in ranked) {
      if (used.contains(recipe.id)) continue;
      if (recipe.estCostFor(item.meal.portions) >= item.cost) continue;
      used.add(recipe.id);
      swaps.add(
        CheaperSwap(meal: item.meal, current: item.recipe, replacement: recipe),
      );
      break;
    }
  }
  swaps.sort((a, b) => b.saving.compareTo(a.saving));
  return swaps.take(limit).toList();
}

/// Cheaper swaps for the active plan.
final cheaperSwapsProvider = Provider<List<CheaperSwap>>((ref) {
  return cheaperSwaps(
    plan: ref.watch(mealPlanProvider),
    safe: ref.watch(safeRecipesProvider),
    recipeById: (id) => ref.watch(recipeByIdProvider(id)),
    dietTags: ref.watch(userProfileProvider).dietTags,
  );
});
