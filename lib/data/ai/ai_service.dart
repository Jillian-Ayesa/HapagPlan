import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// One slot filled by the AI, with its one-line reason.
typedef AiPick = ({
  DayOfWeek day,
  MealType mealType,
  String recipeId,
  String reason,
});

/// An AI chat answer: text plus recipe ids to show as cards.
typedef AiChatReply = ({String text, List<String> recipeIds});

/// One earlier chat turn sent as context.
typedef AiChatTurn = ({bool fromUser, String text});

/// What the AI needs to plan a week. Only recipes, budget, diet tags and
/// allergens: never the user's name or email.
@immutable
class AiPlanRequest {
  const AiPlanRequest({
    required this.slots,
    required this.budgetMin,
    required this.budgetMax,
    required this.portions,
    required this.dietTags,
    required this.allergens,
    required this.recipes,
  });

  final List<PlanSlot> slots;
  final int budgetMin;
  final int budgetMax;
  final int portions;
  final List<DietTag> dietTags;
  final List<Allergen> allergens;

  /// Already allergen-safe. The server filters again.
  final List<Recipe> recipes;
}

@immutable
class AiChatRequest {
  const AiChatRequest({
    required this.message,
    required this.history,
    required this.portions,
    required this.dietTags,
    required this.allergens,
    required this.recipes,
  });

  final String message;
  final List<AiChatTurn> history;
  final int portions;
  final List<DietTag> dietTags;
  final List<Allergen> allergens;

  /// Already allergen-safe. The server filters again.
  final List<Recipe> recipes;
}

/// The AI couldn't answer: offline, quota, not set up or a bad reply.
/// Callers fall back to HapagPlan's built-in picks.
class AiUnavailable implements Exception {
  const AiUnavailable(this.reason);

  final String reason;

  @override
  String toString() => 'AiUnavailable($reason)';
}

/// Real AI suggestions. Results only name recipes from the request; the
/// caller still checks every id against the user's safe recipes.
abstract interface class AiService {
  /// Throws [AiUnavailable].
  Future<List<AiPick>> planWeek(AiPlanRequest request);

  /// Throws [AiUnavailable].
  Future<AiChatReply> chat(AiChatRequest request);
}
