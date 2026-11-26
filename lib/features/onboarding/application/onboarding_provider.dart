import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/budget_range.dart';
import '../../../data/models/models.dart';
import '../../auth/application/auth_provider.dart';

/// Answers collected during onboarding. Kept in memory for now.
@immutable
class OnboardingState {
  const OnboardingState({
    this.name = '',
    this.householdSize = 4,
    this.dietTags = const {},
    this.allergens = const {},
    this.budgetMin = UserProfile.defaultBudgetMin,
    this.budgetMax = UserProfile.defaultBudgetMax,
  });

  static const int minHouseholdSize = 1;
  static const int maxHouseholdSize = 10;

  final String name;
  final int householdSize;
  final Set<DietTag> dietTags;
  final Set<Allergen> allergens;

  /// Weekly budget in PHP. Null while its field is empty.
  final int? budgetMin;
  final int? budgetMax;

  bool get hasName => name.trim().isNotEmpty;

  BudgetErrors get budgetErrors => budgetErrorsFor(budgetMin, budgetMax);

  bool get hasValidBudget => !budgetErrors.hasAny;

  /// The answers as a profile. An invalid budget falls back to the default.
  UserProfile toUserProfile() => UserProfile(
    name: name.trim(),
    householdSize: householdSize,
    dietTags: dietTags.toList(),
    allergens: allergens.toList(),
    weeklyBudgetMin: hasValidBudget ? budgetMin! : UserProfile.defaultBudgetMin,
    weeklyBudgetMax: hasValidBudget ? budgetMax! : UserProfile.defaultBudgetMax,
  );

  OnboardingState copyWith({
    String? name,
    int? householdSize,
    Set<DietTag>? dietTags,
    Set<Allergen>? allergens,
    int? Function()? budgetMin,
    int? Function()? budgetMax,
  }) {
    return OnboardingState(
      name: name ?? this.name,
      householdSize: householdSize ?? this.householdSize,
      dietTags: dietTags ?? this.dietTags,
      allergens: allergens ?? this.allergens,
      budgetMin: budgetMin != null ? budgetMin() : this.budgetMin,
      budgetMax: budgetMax != null ? budgetMax() : this.budgetMax,
    );
  }
}

class OnboardingNotifier extends Notifier<OnboardingState> {
  /// Starts with the first name from the Google account, if there is one.
  @override
  OnboardingState build() =>
      OnboardingState(name: ref.read(authUserProvider)?.firstName ?? '');

  void setName(String name) => state = state.copyWith(name: name);

  void setHouseholdSize(int size) => state = state.copyWith(
    householdSize: size.clamp(
      OnboardingState.minHouseholdSize,
      OnboardingState.maxHouseholdSize,
    ),
  );

  void toggleDietTag(DietTag tag) =>
      state = state.copyWith(dietTags: _toggled(state.dietTags, tag));

  void toggleAllergen(Allergen allergen) =>
      state = state.copyWith(allergens: _toggled(state.allergens, allergen));

  /// Sets the weekly budget. Either end is null while its field is empty.
  void setBudget(int? min, int? max) =>
      state = state.copyWith(budgetMin: () => min, budgetMax: () => max);

  void reset() => state = build();

  static Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
      OnboardingNotifier.new,
    );
