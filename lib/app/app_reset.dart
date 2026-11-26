import 'package:flutter_riverpod/misc.dart';

import '../data/mock/mock_providers.dart';
import '../features/assistant/application/assistant_provider.dart';
import '../features/grocery/application/grocery_list_provider.dart';
import '../features/onboarding/application/onboarding_provider.dart';
import '../features/planner/application/plan_setup_provider.dart';
import '../features/recipes/application/recipe_browser_provider.dart';

/// Every provider that holds something the user entered. Resetting them
/// returns the app to a fresh install. Add new user state here.
final List<ProviderOrFamily> userStateProviders = [
  savedProfileProvider,
  onboardingProvider,
  mealPlanProvider,
  planSetupProvider,
  groceryChecksProvider,
  favoriteRecipesProvider,
  recipeFiltersProvider,
  assistantProvider,
];

/// Clears all user data. Pass `ref.invalidate` (or a container's).
void resetAppData(void Function(ProviderOrFamily provider) invalidate) {
  userStateProviders.forEach(invalidate);
}
