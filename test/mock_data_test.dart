import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hapag_plan/data/mock/mock_plan.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';

void main() {
  test('there are 10 recipes with unique ids and 4 to 8 ordered steps', () {
    expect(mockRecipes, hasLength(10));
    expect(mockRecipes.map((r) => r.id).toSet(), hasLength(10));
    for (final recipe in mockRecipes) {
      expect(recipe.steps.length, inInclusiveRange(4, 8), reason: recipe.id);
      expect(
        recipe.steps.map((s) => s.order),
        List.generate(recipe.steps.length, (i) => i + 1),
        reason: recipe.id,
      );
    }
  });

  test('diet tags do not contradict allergens', () {
    for (final recipe in mockRecipes) {
      if (recipe.dietTags.contains(DietTag.vegan)) {
        expect(recipe.dietTags, contains(DietTag.vegetarian));
        expect(
          recipe.allergens,
          isNot(anyOf(contains(Allergen.milk), contains(Allergen.eggs))),
          reason: recipe.id,
        );
      }
    }
  });

  test('every planned meal points to a real recipe on a cooking day', () {
    for (final meal in mockMealPlan.meals) {
      expect(findMockRecipe(meal.recipeId), isNotNull, reason: meal.recipeId);
      expect(mockMealPlan.cookingDays, contains(meal.day));
      expect(mockMealPlan.mealTypes, contains(meal.mealType));
    }
  });

  test('safe recipes exclude the user allergens', () {
    final container = ProviderContainer(
      overrides: [
        userProfileProvider.overrideWithValue(
          mockUserProfile.copyWith(allergens: [Allergen.soy]),
        ),
      ],
    );
    addTearDown(container.dispose);

    final safe = container.read(safeRecipesProvider);
    expect(safe, isNotEmpty);
    expect(safe.any((r) => r.allergens.contains(Allergen.soy)), isFalse);
  });
}
