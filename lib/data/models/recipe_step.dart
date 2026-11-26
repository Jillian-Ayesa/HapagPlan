import 'package:flutter/foundation.dart';

/// One cooking step. [timerSeconds] is set when the step has a timed wait.
@immutable
class RecipeStep {
  const RecipeStep({
    required this.order,
    required this.instruction,
    this.timerSeconds,
  });

  final int order;
  final String instruction;
  final int? timerSeconds;

  bool get hasTimer => timerSeconds != null;

  RecipeStep copyWith({int? order, String? instruction, int? timerSeconds}) {
    return RecipeStep(
      order: order ?? this.order,
      instruction: instruction ?? this.instruction,
      timerSeconds: timerSeconds ?? this.timerSeconds,
    );
  }
}
