import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'recipe_ingredient.dart';
import 'recipe_step.dart';

@immutable
class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    this.description = '',
    required this.imageUrl,
    required this.category,
    required this.mealTypes,
    required this.dietTags,
    required this.allergens,
    required this.baseServings,
    required this.estCostPerServing,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.caloriesPerServing,
    required this.ingredients,
    required this.steps,
  });

  final String id;
  final String title;

  /// One or two short sentences shown under the title.
  final String description;

  /// Asset path or network URL for the dish photo.
  final String imageUrl;
  final RecipeCategory category;
  final List<MealType> mealTypes;
  final List<DietTag> dietTags;
  final List<Allergen> allergens;

  /// Servings the ingredient quantities are written for.
  final int baseServings;

  /// Rough cost per serving in PHP. Always show it as "approx. ₱".
  final double estCostPerServing;
  final int prepMinutes;
  final int cookMinutes;
  final int caloriesPerServing;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;

  int get totalMinutes => prepMinutes + cookMinutes;

  /// Rough cost in PHP for [servings] portions.
  double estCostFor(int servings) => estCostPerServing * servings;

  bool containsAnyAllergen(Iterable<Allergen> excluded) =>
      excluded.any(allergens.contains);

  bool hasAllDietTags(Iterable<DietTag> required) =>
      required.every(dietTags.contains);

  Recipe copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    RecipeCategory? category,
    List<MealType>? mealTypes,
    List<DietTag>? dietTags,
    List<Allergen>? allergens,
    int? baseServings,
    double? estCostPerServing,
    int? prepMinutes,
    int? cookMinutes,
    int? caloriesPerServing,
    List<RecipeIngredient>? ingredients,
    List<RecipeStep>? steps,
  }) {
    return Recipe(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      mealTypes: mealTypes ?? this.mealTypes,
      dietTags: dietTags ?? this.dietTags,
      allergens: allergens ?? this.allergens,
      baseServings: baseServings ?? this.baseServings,
      estCostPerServing: estCostPerServing ?? this.estCostPerServing,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      caloriesPerServing: caloriesPerServing ?? this.caloriesPerServing,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
    );
  }
}
