/// Route paths. Use these instead of string literals.
abstract final class AppRoutes {
  static const splash = '/';
  static const signIn = '/sign-in';
  static const onboardingProfile = '/onboarding/profile';
  static const onboardingDiet = '/onboarding/diet';
  static const onboardingBudget = '/onboarding/budget';

  // Bottom-bar tabs
  static const home = '/home';
  static const planner = '/planner';
  static const assistant = '/assistant';
  static const recipes = '/recipes';
  static const grocery = '/grocery';

  static const plannerSetup = '/planner/setup';
  static const budget = '/budget';
  static const settings = '/settings';

  /// TEMPORARY: shared widget gallery. Remove with WidgetGalleryScreen.
  static const gallery = '/gallery';

  static String mealPlan(String id) => '/planner/plan/$id';
  static String slotPick(String slotId) => '/planner/slot/$slotId/pick';
  static String recipe(String id) => '/recipes/$id';

  /// Cooking mode, with ingredient amounts scaled to [portions] if given.
  static String cook(String recipeId, {int? portions}) => portions == null
      ? '/cook/$recipeId'
      : '/cook/$recipeId?portions=$portions';
}
