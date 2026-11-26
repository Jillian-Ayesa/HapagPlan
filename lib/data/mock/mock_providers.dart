import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'mock_plan.dart';
import 'mock_recipes.dart';

/// Every recipe, unfiltered. Screens that suggest or list meals should use
/// [safeRecipesProvider] instead.
final recipesProvider = Provider<List<Recipe>>((ref) => mockRecipes);

final recipeByIdProvider = Provider.family<Recipe?, String>(
  (ref, id) => findMockRecipe(id),
);

/// The profile saved at the end of onboarding, or null before that.
final savedProfileProvider =
    NotifierProvider<SavedProfileNotifier, UserProfile?>(
      SavedProfileNotifier.new,
    );

class SavedProfileNotifier extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => null;

  void save(UserProfile profile) => state = profile;
}

/// The current user: the onboarding answers once saved, else the mock.
final userProfileProvider = Provider<UserProfile>(
  (ref) => ref.watch(savedProfileProvider) ?? mockUserProfile,
);

/// Recipes with none of the user's allergens. Allergens are a hard
/// exclusion, so this is the list to show or suggest from.
final safeRecipesProvider = Provider<List<Recipe>>((ref) {
  final allergens = ref.watch(userProfileProvider).allergens;
  return ref
      .watch(recipesProvider)
      .where((recipe) => !recipe.containsAnyAllergen(allergens))
      .toList();
});

/// The active weekly plan, editable in memory.
final mealPlanProvider = NotifierProvider<MealPlanNotifier, MealPlan>(
  MealPlanNotifier.new,
);

class MealPlanNotifier extends Notifier<MealPlan> {
  @override
  MealPlan build() {
    // Allergens are a hard exclusion. When they change (e.g. in Settings),
    // drop the meals that are no longer safe but keep the rest of the plan.
    ref.listen(
      safeRecipesProvider,
      (_, safe) => state = _onlySafe(state, safe),
    );
    return _onlySafe(mockMealPlan, ref.read(safeRecipesProvider));
  }

  static MealPlan _onlySafe(MealPlan plan, List<Recipe> safe) {
    final safeIds = {for (final r in safe) r.id};
    return plan.copyWith(
      meals: [
        for (final meal in plan.meals)
          if (safeIds.contains(meal.recipeId)) meal,
      ],
    );
  }

  void replace(MealPlan plan) => state = plan;

  /// Sets this week's budget range in PHP. Meals stay as they are.
  void setBudget(int min, int max) => state = state.copyWith(
    budgetMin: min.toDouble(),
    budgetMax: max.toDouble(),
  );

  /// Puts [meal] in its slot, replacing whatever was there.
  void setMeal(PlannedMeal meal) => state = state.copyWith(
    meals: [
      for (final m in state.meals)
        if (m.slot != meal.slot) m,
      meal,
    ],
  );

  void clearSlot(PlanSlot slot) => state = state.copyWith(
    meals: [
      for (final m in state.meals)
        if (m.slot != slot) m,
    ],
  );

  /// Empties this week's plan: no days, meal types or meals. The week,
  /// budget and portions stay as starting points for the next setup.
  void clear() => state = state.copyWith(
    cookingDays: const [],
    mealTypes: const [],
    meals: const [],
  );

  void toggleLock(PlanSlot slot) {
    final meal = state.mealAt(slot);
    if (meal != null) setMeal(meal.copyWith(isLocked: !meal.isLocked));
  }
}

/// Rough total cost of the plan in PHP. Show it as "approx. ₱".
final mealPlanEstCostProvider = Provider<double>((ref) {
  final plan = ref.watch(mealPlanProvider);
  var total = 0.0;
  for (final meal in plan.meals) {
    final recipe = ref.watch(recipeByIdProvider(meal.recipeId));
    if (recipe != null) total += recipe.estCostFor(meal.portions);
  }
  return total;
});
