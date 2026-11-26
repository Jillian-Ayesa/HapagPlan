import '../models/models.dart';

/// Sample household: 4 people, no diet tags or allergens.
const UserProfile mockUserProfile = UserProfile(name: 'Ana', householdSize: 4);

/// Monday of the current week, so the mock plan always looks current.
DateTime _thisWeeksMonday() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - (now.weekday - 1));
}

/// Dinners on Mon, Wed and Fri for 4 people, weekly budget ₱1,500–₱2,500.
final MealPlan mockMealPlan = MealPlan(
  weekStartDate: _thisWeeksMonday(),
  cookingDays: const [DayOfWeek.monday, DayOfWeek.wednesday, DayOfWeek.friday],
  mealTypes: const [MealType.dinner],
  budgetMin: 1500,
  budgetMax: 2500,
  portions: 4,
  meals: const [
    PlannedMeal(
      day: DayOfWeek.monday,
      mealType: MealType.dinner,
      recipeId: 'sinigang_na_baboy',
      portions: 4,
      source: MealSource.ai,
      aiReason:
          'A warm sabaw to start the week, and it uses the same sitaw, '
          'eggplant and okra as Friday’s pinakbet.',
    ),
    PlannedMeal(
      day: DayOfWeek.wednesday,
      mealType: MealType.dinner,
      recipeId: 'chicken_adobo',
      portions: 4,
      source: MealSource.manual,
      isLocked: true,
    ),
    PlannedMeal(
      day: DayOfWeek.friday,
      mealType: MealType.dinner,
      recipeId: 'pinakbet',
      portions: 4,
      source: MealSource.ai,
      aiReason:
          'A budget-friendly gulay dish that finishes the leftover '
          'vegetables from Monday.',
    ),
  ],
);
