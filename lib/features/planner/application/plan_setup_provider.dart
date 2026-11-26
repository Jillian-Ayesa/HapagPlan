import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/budget_range.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';

/// One-tap day selections on the plan setup screen.
enum DayPreset {
  monWedFri('M/W/F', {DayOfWeek.monday, DayOfWeek.wednesday, DayOfWeek.friday}),
  tueThu('T/Th', {DayOfWeek.tuesday, DayOfWeek.thursday}),
  weekdays('Weekdays', {
    DayOfWeek.monday,
    DayOfWeek.tuesday,
    DayOfWeek.wednesday,
    DayOfWeek.thursday,
    DayOfWeek.friday,
  }),
  everyDay('Every day', {...DayOfWeek.values});

  const DayPreset(this.label, this.days);

  final String label;
  final Set<DayOfWeek> days;

  bool matches(Set<DayOfWeek> selected) =>
      selected.length == days.length && selected.containsAll(days);
}

/// Answers on the "Plan your week" screen.
@immutable
class PlanSetupState {
  const PlanSetupState({
    required this.days,
    required this.mealTypes,
    required this.portions,
    required this.budgetMin,
    required this.budgetMax,
  });

  static const minPortions = 1;
  static const maxPortions = 10;

  final Set<DayOfWeek> days;
  final Set<MealType> mealTypes;
  final int portions;

  /// Null while the field is empty.
  final int? budgetMin;
  final int? budgetMax;

  int get mealCount => days.length * mealTypes.length;

  BudgetErrors get budgetErrors => budgetErrorsFor(budgetMin, budgetMax);

  /// First problem to show in the summary, or null when ready to plan.
  String? get problem {
    if (days.isEmpty) return 'Pick at least one cooking day';
    if (mealTypes.isEmpty) return 'Pick at least one meal';
    if (budgetErrors.hasAny) return 'Check your weekly budget';
    return null;
  }

  bool get isValid => problem == null;

  PlanSetupState copyWith({
    Set<DayOfWeek>? days,
    Set<MealType>? mealTypes,
    int? portions,
    int? Function()? budgetMin,
    int? Function()? budgetMax,
  }) {
    return PlanSetupState(
      days: days ?? this.days,
      mealTypes: mealTypes ?? this.mealTypes,
      portions: portions ?? this.portions,
      budgetMin: budgetMin != null ? budgetMin() : this.budgetMin,
      budgetMax: budgetMax != null ? budgetMax() : this.budgetMax,
    );
  }
}

/// Keeps the plan setup answers in memory. Starts from the current plan and
/// the user's household size.
class PlanSetupNotifier extends Notifier<PlanSetupState> {
  @override
  PlanSetupState build() {
    final plan = ref.read(mealPlanProvider);
    final household = ref.read(userProfileProvider).householdSize;

    return PlanSetupState(
      days: {...plan.cookingDays},
      mealTypes: {...plan.mealTypes},
      portions: household.clamp(
        PlanSetupState.minPortions,
        PlanSetupState.maxPortions,
      ),
      budgetMin: plan.budgetMin.round(),
      budgetMax: plan.budgetMax.round(),
    );
  }

  void toggleDay(DayOfWeek day) =>
      state = state.copyWith(days: _toggle(state.days, day));

  void applyPreset(DayPreset preset) =>
      state = state.copyWith(days: {...preset.days});

  void toggleMealType(MealType type) =>
      state = state.copyWith(mealTypes: _toggle(state.mealTypes, type));

  void setPortions(int value) => state = state.copyWith(
    portions: value.clamp(
      PlanSetupState.minPortions,
      PlanSetupState.maxPortions,
    ),
  );

  /// Sets the weekly budget. Either end is null while its field is empty.
  void setBudget(int? min, int? max) =>
      state = state.copyWith(budgetMin: () => min, budgetMax: () => max);

  static Set<T> _toggle<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};
}

final planSetupProvider = NotifierProvider<PlanSetupNotifier, PlanSetupState>(
  PlanSetupNotifier.new,
);
