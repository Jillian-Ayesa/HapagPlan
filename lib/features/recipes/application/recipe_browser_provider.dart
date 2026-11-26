import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';

/// Quick filter chips on the Recipes screen: meal types and categories.
enum RecipeChip {
  all('All'),
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  merienda('Merienda'),
  ulam('Ulam'),
  sabaw('Sabaw'),
  gulay('Gulay');

  const RecipeChip(this.label);

  final String label;

  bool matches(Recipe recipe) => switch (this) {
    all => true,
    breakfast =>
      recipe.mealTypes.contains(MealType.breakfast) ||
          recipe.category == RecipeCategory.almusal,
    lunch => recipe.mealTypes.contains(MealType.lunch),
    dinner => recipe.mealTypes.contains(MealType.dinner),
    merienda => recipe.category == RecipeCategory.merienda,
    ulam => recipe.category == RecipeCategory.ulam,
    sabaw => recipe.category == RecipeCategory.sabaw,
    gulay => recipe.category == RecipeCategory.gulay,
  };
}

/// Search, chip and filter-sheet choices for the Recipes screen. Allergens
/// are not here: they are always excluded (see [safeRecipesProvider]).
@immutable
class RecipeFilters {
  const RecipeFilters({
    this.chip = RecipeChip.all,
    this.query = '',
    this.dietTags = const {},
    this.maxCostPerServing,
    this.maxMinutes,
  });

  /// Choices for "max approx. cost per serving" in PHP; null means any.
  static const costOptions = <int?>[null, 40, 60, 80, 100];

  /// Choices for "max cooking time" (prep + cook) in minutes; null is any.
  static const minuteOptions = <int?>[null, 30, 45, 60, 90];

  final RecipeChip chip;
  final String query;
  final Set<DietTag> dietTags;
  final int? maxCostPerServing;
  final int? maxMinutes;

  /// Filters set in the bottom sheet, for the badge on the filter button.
  int get sheetFilterCount =>
      dietTags.length +
      (maxCostPerServing == null ? 0 : 1) +
      (maxMinutes == null ? 0 : 1);

  bool matches(Recipe recipe) {
    final q = query.trim().toLowerCase();
    return chip.matches(recipe) &&
        recipe.hasAllDietTags(dietTags) &&
        (maxCostPerServing == null ||
            recipe.estCostPerServing <= maxCostPerServing!) &&
        (maxMinutes == null || recipe.totalMinutes <= maxMinutes!) &&
        (q.isEmpty ||
            recipe.title.toLowerCase().contains(q) ||
            recipe.category.label.toLowerCase().contains(q) ||
            recipe.ingredients.any((i) => i.name.toLowerCase().contains(q)));
  }

  /// Copy with the bottom-sheet filters taken from [sheet].
  RecipeFilters withSheet(RecipeFilters sheet) => RecipeFilters(
    chip: chip,
    query: query,
    dietTags: sheet.dietTags,
    maxCostPerServing: sheet.maxCostPerServing,
    maxMinutes: sheet.maxMinutes,
  );

  RecipeFilters copyWith({
    RecipeChip? chip,
    String? query,
    Set<DietTag>? dietTags,
    int? Function()? maxCostPerServing,
    int? Function()? maxMinutes,
  }) {
    return RecipeFilters(
      chip: chip ?? this.chip,
      query: query ?? this.query,
      dietTags: dietTags ?? this.dietTags,
      maxCostPerServing: maxCostPerServing != null
          ? maxCostPerServing()
          : this.maxCostPerServing,
      maxMinutes: maxMinutes != null ? maxMinutes() : this.maxMinutes,
    );
  }
}

class RecipeFiltersNotifier extends Notifier<RecipeFilters> {
  /// Starts with the user's own diet tags turned on.
  @override
  RecipeFilters build() =>
      RecipeFilters(dietTags: {...ref.read(userProfileProvider).dietTags});

  void setChip(RecipeChip chip) => state = state.copyWith(chip: chip);

  void setQuery(String query) => state = state.copyWith(query: query);

  void applySheet(RecipeFilters sheet) => state = state.withSheet(sheet);

  /// Clears search, chip and sheet filters.
  void reset() => state = const RecipeFilters();
}

final recipeFiltersProvider =
    NotifierProvider<RecipeFiltersNotifier, RecipeFilters>(
      RecipeFiltersNotifier.new,
    );

/// Allergen-safe recipes that match [filters], in catalogue order.
List<Recipe> filterRecipes(List<Recipe> safe, RecipeFilters filters) =>
    safe.where(filters.matches).toList();

/// Safe recipes matching the current search, chip and filters.
final filteredRecipesProvider = Provider<List<Recipe>>(
  (ref) => filterRecipes(
    ref.watch(safeRecipesProvider),
    ref.watch(recipeFiltersProvider),
  ),
);

/// The best match for the user: fits their diet and, for the active plan's
/// portions, costs no more than 15% over the per-meal target. Closest to
/// the target wins. Null when nothing fits.
final recommendedRecipeProvider = Provider<Recipe?>((ref) {
  final plan = ref.watch(mealPlanProvider);
  final diet = ref.watch(userProfileProvider).dietTags;
  final target = plan.perMealTarget;
  final fits = ref
      .watch(filteredRecipesProvider)
      .where(
        (r) =>
            r.hasAllDietTags(diet) &&
            (target <= 0 || r.estCostFor(plan.portions) <= target * 1.15),
      )
      .toList();
  if (fits.isEmpty) return null;
  double gap(Recipe r) => (r.estCostFor(plan.portions) - target).abs();
  fits.sort((a, b) => gap(a).compareTo(gap(b)));
  return fits.first;
});

/// Ids of recipes the user has hearted. In memory only for now.
final favoriteRecipesProvider =
    NotifierProvider<FavoriteRecipesNotifier, Set<String>>(
      FavoriteRecipesNotifier.new,
    );

class FavoriteRecipesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String recipeId) => state = state.contains(recipeId)
      ? ({...state}..remove(recipeId))
      : {...state, recipeId};
}
