import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'plan_slot.dart';
import 'planned_meal.dart';

/// One week's plan. Budget values are a weekly range in PHP.
@immutable
class MealPlan {
  const MealPlan({
    required this.weekStartDate,
    required this.cookingDays,
    required this.mealTypes,
    required this.budgetMin,
    required this.budgetMax,
    required this.meals,
    this.portions = 4,
  });

  /// Monday of the planned week.
  final DateTime weekStartDate;
  final List<DayOfWeek> cookingDays;
  final List<MealType> mealTypes;
  final double budgetMin;
  final double budgetMax;
  final List<PlannedMeal> meals;

  /// Default portions for new meals in this plan.
  final int portions;

  List<PlannedMeal> mealsOn(DayOfWeek day) =>
      meals.where((meal) => meal.day == day).toList();

  /// Every day × meal type cell, Monday first and breakfast first.
  List<PlanSlot> get slots {
    final days = [...cookingDays]..sort((a, b) => a.index - b.index);
    final types = [...mealTypes]..sort((a, b) => a.index - b.index);
    return [
      for (final day in days)
        for (final type in types) PlanSlot(day, type),
    ];
  }

  /// Budget per planned meal in PHP: the middle of the weekly range divided
  /// by the number of slots. Zero when the plan has no slots.
  double get perMealTarget {
    final count = slots.length;
    return count == 0 ? 0 : (budgetMin + budgetMax) / 2 / count;
  }

  /// The meal in [slot], or null when the slot is empty.
  PlannedMeal? mealAt(PlanSlot slot) {
    for (final meal in meals) {
      if (meal.slot == slot) return meal;
    }
    return null;
  }

  /// Date of [day] in this plan's week.
  DateTime dateOf(DayOfWeek day) => DateTime(
    weekStartDate.year,
    weekStartDate.month,
    weekStartDate.day + day.index,
  );

  MealPlan copyWith({
    DateTime? weekStartDate,
    List<DayOfWeek>? cookingDays,
    List<MealType>? mealTypes,
    double? budgetMin,
    double? budgetMax,
    List<PlannedMeal>? meals,
    int? portions,
  }) {
    return MealPlan(
      weekStartDate: weekStartDate ?? this.weekStartDate,
      cookingDays: cookingDays ?? this.cookingDays,
      mealTypes: mealTypes ?? this.mealTypes,
      budgetMin: budgetMin ?? this.budgetMin,
      budgetMax: budgetMax ?? this.budgetMax,
      meals: meals ?? this.meals,
      portions: portions ?? this.portions,
    );
  }
}
