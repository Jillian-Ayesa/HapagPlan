import 'package:flutter/foundation.dart';

import 'enums.dart';

/// One day + meal type cell of a weekly plan, e.g. Monday dinner.
@immutable
class PlanSlot {
  const PlanSlot(this.day, this.mealType);

  final DayOfWeek day;
  final MealType mealType;

  /// URL-safe id used in routes, e.g. `monday-dinner`.
  String get id => '${day.name}-${mealType.name}';

  /// e.g. "Monday dinner".
  String get label => '${day.label} ${mealType.label.toLowerCase()}';

  /// Parses an [id]; returns null when it isn't a valid slot.
  static PlanSlot? tryParse(String id) {
    final parts = id.split('-');
    if (parts.length != 2) return null;
    final day = DayOfWeek.values.where((d) => d.name == parts[0]);
    final type = MealType.values.where((t) => t.name == parts[1]);
    if (day.isEmpty || type.isEmpty) return null;
    return PlanSlot(day.first, type.first);
  }

  @override
  bool operator ==(Object other) =>
      other is PlanSlot && other.day == day && other.mealType == mealType;

  @override
  int get hashCode => Object.hash(day, mealType);

  @override
  String toString() => 'PlanSlot($id)';
}
