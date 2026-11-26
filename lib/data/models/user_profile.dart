import 'package:flutter/foundation.dart';

import 'enums.dart';

@immutable
class UserProfile {
  const UserProfile({
    required this.name,
    required this.householdSize,
    this.dietTags = const [],
    this.allergens = const [],
    this.weeklyBudgetMin = defaultBudgetMin,
    this.weeklyBudgetMax = defaultBudgetMax,
  });

  /// Weekly budget used until the user picks one, in PHP.
  static const defaultBudgetMin = 1500;
  static const defaultBudgetMax = 2500;

  final String name;
  final int householdSize;
  final List<DietTag> dietTags;
  final List<Allergen> allergens;

  /// The user's usual weekly food budget in PHP. New plans start from it.
  final int weeklyBudgetMin;
  final int weeklyBudgetMax;

  UserProfile copyWith({
    String? name,
    int? householdSize,
    List<DietTag>? dietTags,
    List<Allergen>? allergens,
    int? weeklyBudgetMin,
    int? weeklyBudgetMax,
  }) {
    return UserProfile(
      name: name ?? this.name,
      householdSize: householdSize ?? this.householdSize,
      dietTags: dietTags ?? this.dietTags,
      allergens: allergens ?? this.allergens,
      weeklyBudgetMin: weeklyBudgetMin ?? this.weeklyBudgetMin,
      weeklyBudgetMax: weeklyBudgetMax ?? this.weeklyBudgetMax,
    );
  }
}
