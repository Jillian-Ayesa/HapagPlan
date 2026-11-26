import 'package:flutter/foundation.dart';

/// Weekly budget limits in PHP, shared by onboarding and plan setup.
abstract final class BudgetLimits {
  static const floor = 500;
  static const ceiling = 10000;

  /// Slider step.
  static const step = 100;
}

/// Why a budget field is invalid. Null fields mean the value is fine.
@immutable
class BudgetErrors {
  const BudgetErrors({this.min, this.max});

  final String? min;
  final String? max;

  bool get hasAny => min != null || max != null;
}

/// Checks a weekly budget range: both set, within the limits, and Max
/// above Min.
BudgetErrors budgetErrorsFor(int? min, int? max) {
  String? check(int? value, String name) {
    if (value == null) return 'Enter a $name';
    if (value < BudgetLimits.floor) return 'At least ₱500';
    if (value > BudgetLimits.ceiling) return 'At most ₱10,000';
    return null;
  }

  final minError = check(min, 'minimum');
  var maxError = check(max, 'maximum');
  if (minError == null && maxError == null && min! >= max!) {
    maxError = 'Must be more than Min';
  }
  return BudgetErrors(min: minError, max: maxError);
}
