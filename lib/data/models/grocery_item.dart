import 'package:flutter/foundation.dart';

import 'enums.dart';

/// One line of the merged weekly grocery list.
@immutable
class GroceryItem {
  const GroceryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    this.estCost = 0,
    this.isCustom = false,
    this.alreadyHave = false,
    this.purchased = false,
  });

  /// Merge key: the same ingredient in a compatible unit has the same id,
  /// e.g. `garlic|clove` or `pork belly|mass`.
  final String id;
  final String name;

  /// Zero when no amount was given (custom items).
  final double quantity;
  final String unit;
  final GroceryCategory category;

  /// Rough cost in PHP. Always show it as "approx. ₱".
  final double estCost;

  /// Added by the user rather than from a planned meal.
  final bool isCustom;

  /// Already in the user's pantry, so not counted as something to buy.
  final bool alreadyHave;
  final bool purchased;

  GroceryItem copyWith({
    String? id,
    String? name,
    double? quantity,
    String? unit,
    GroceryCategory? category,
    double? estCost,
    bool? isCustom,
    bool? alreadyHave,
    bool? purchased,
  }) {
    return GroceryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      category: category ?? this.category,
      estCost: estCost ?? this.estCost,
      isCustom: isCustom ?? this.isCustom,
      alreadyHave: alreadyHave ?? this.alreadyHave,
      purchased: purchased ?? this.purchased,
    );
  }
}
