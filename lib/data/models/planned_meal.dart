import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'plan_slot.dart';

/// A recipe placed in one day + meal slot of the plan.
@immutable
class PlannedMeal {
  const PlannedMeal({
    required this.day,
    required this.mealType,
    required this.recipeId,
    required this.portions,
    required this.source,
    this.isLocked = false,
    this.aiReason,
  });

  final DayOfWeek day;
  final MealType mealType;
  final String recipeId;
  final int portions;

  /// Locked meals are kept when the AI regenerates the plan.
  final bool isLocked;
  final MealSource source;

  /// Short explanation shown for AI picks.
  final String? aiReason;

  PlanSlot get slot => PlanSlot(day, mealType);

  PlannedMeal copyWith({
    DayOfWeek? day,
    MealType? mealType,
    String? recipeId,
    int? portions,
    bool? isLocked,
    MealSource? source,
    String? aiReason,
  }) {
    return PlannedMeal(
      day: day ?? this.day,
      mealType: mealType ?? this.mealType,
      recipeId: recipeId ?? this.recipeId,
      portions: portions ?? this.portions,
      isLocked: isLocked ?? this.isLocked,
      source: source ?? this.source,
      aiReason: aiReason ?? this.aiReason,
    );
  }
}
