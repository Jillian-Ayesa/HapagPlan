import 'package:flutter/foundation.dart';

import 'enums.dart';

/// One ingredient line. [quantity] is for the recipe's base servings.
@immutable
class RecipeIngredient {
  const RecipeIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.groceryCategory,
  });

  final String name;
  final double quantity;
  final String unit;
  final GroceryCategory groceryCategory;

  RecipeIngredient copyWith({
    String? name,
    double? quantity,
    String? unit,
    GroceryCategory? groceryCategory,
  }) {
    return RecipeIngredient(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      groceryCategory: groceryCategory ?? this.groceryCategory,
    );
  }
}
