/// Days of the week. `index + 1` matches [DateTime.weekday].
enum DayOfWeek {
  monday('Monday', 'Mon'),
  tuesday('Tuesday', 'Tue'),
  wednesday('Wednesday', 'Wed'),
  thursday('Thursday', 'Thu'),
  friday('Friday', 'Fri'),
  saturday('Saturday', 'Sat'),
  sunday('Sunday', 'Sun');

  const DayOfWeek(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  /// Converts a [DateTime.weekday] value (1 = Monday) to a [DayOfWeek].
  static DayOfWeek fromWeekday(int weekday) => values[weekday - 1];
}

enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner');

  const MealType(this.label);

  final String label;
}

enum DietTag {
  vegan('Vegan'),
  vegetarian('Vegetarian'),
  glutenFree('Gluten-free'),
  keto('Keto'),
  halal('Halal');

  const DietTag(this.label);

  final String label;
}

/// Allergen filtering is a hard exclusion: a recipe containing any of the
/// user's allergens must never be suggested or shown.
enum Allergen {
  milk('Milk'),
  eggs('Eggs'),
  peanuts('Peanuts'),
  nuts('Nuts'),
  sesame('Sesame'),
  soy('Soy'),
  shellfish('Shellfish');

  const Allergen(this.label);

  final String label;
}

enum RecipeCategory {
  ulam('Ulam'),
  sabaw('Sabaw'),
  almusal('Almusal'),
  merienda('Merienda'),
  gulay('Gulay');

  const RecipeCategory(this.label);

  final String label;
}

/// Grocery list section, named the way Filipino shoppers think of the
/// palengke and grocery aisles.
enum GroceryCategory {
  gulay('Gulay', 'Vegetables & fruit'),
  karne('Karne', 'Meat'),
  isda('Isda', 'Fish & seafood'),
  pantry('Pantry', 'Rice, sauces & spices'),
  dairy('Dairy', 'Eggs & milk');

  const GroceryCategory(this.label, this.description);

  final String label;

  /// English hint shown under the section name.
  final String description;
}

/// Who picked a planned meal.
enum MealSource {
  ai('AI pick'),
  manual('Your pick');

  const MealSource(this.label);

  final String label;
}
