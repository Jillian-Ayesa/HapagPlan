import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../theme/app_colors.dart';

/// Icon and pastel colour for each grocery section, shared by the
/// grocery list and the recipe ingredients.
extension GroceryCategoryStyle on GroceryCategory {
  IconData get icon => switch (this) {
    GroceryCategory.gulay => Icons.eco_outlined,
    GroceryCategory.karne => Icons.kebab_dining_outlined,
    GroceryCategory.isda => Icons.set_meal_outlined,
    GroceryCategory.pantry => Icons.kitchen_outlined,
    GroceryCategory.dairy => Icons.egg_outlined,
  };

  Color get tileColor => switch (this) {
    GroceryCategory.gulay => AppColors.tileMint,
    GroceryCategory.karne => AppColors.tilePink,
    GroceryCategory.isda => AppColors.tileBlue,
    GroceryCategory.pantry => AppColors.tileYellow,
    GroceryCategory.dairy => AppColors.tileLavender,
  };
}
