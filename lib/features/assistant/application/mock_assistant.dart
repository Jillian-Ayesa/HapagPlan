import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';

/// Mock stand-in for the AI assistant. Reads the prompt for a few intents
/// (cheap meals, an ingredient, a diet) and answers with a short text and
/// up to two allergen-safe recipes. Replace with a real AI call later;
/// the chat only uses [mockAssistantReply].

/// An assistant answer: text plus recipe ids to show as cards.
typedef AssistantReply = ({String text, List<String> recipeIds});

/// The suggestion chips shown under the chat.
const assistantSuggestions = [
  'Cheap ulam for 4',
  'What can I cook with chicken?',
  'Make my week Halal',
];

/// Ingredients the mock understands, matched against ingredient names.
const _ingredients = [
  'chicken',
  'pork',
  'beef',
  'shrimp',
  'fish',
  'egg',
  'eggplant',
  'squash',
  'tofu',
  'monggo',
];

AssistantReply mockAssistantReply({
  required String prompt,
  required List<Recipe> safe,
  required UserProfile profile,
  required MealPlan plan,
  required Recipe? Function(String id) recipeById,
}) {
  final text = prompt.toLowerCase();
  final portions = _portionsIn(text) ?? profile.householdSize;
  // Recipes the user can eat, preferring their diet tags.
  final preferred = safe.where((r) => r.hasAllDietTags(profile.dietTags));
  final pool = preferred.isNotEmpty ? preferred.toList() : safe;
  final allergyNote = profile.allergens.isEmpty
      ? ''
      : ' These skip your allergens '
            '(${profile.allergens.map((a) => a.label.toLowerCase()).join(', ')}).';

  if (pool.isEmpty) {
    return (
      text:
          'I couldn’t find a recipe that fits your allergies yet. Try '
          'changing your diet preferences in Settings.',
      recipeIds: const [],
    );
  }

  // A diet named in the prompt, e.g. "Make my week Halal".
  for (final tag in DietTag.values) {
    if (!text.contains(tag.label.toLowerCase())) continue;
    final tagged = safe.where((r) => r.dietTags.contains(tag)).toList();
    // Swaps should suit the meals in the plan and not repeat them.
    final planned = {for (final m in plan.meals) m.recipeId};
    final swaps = tagged
        .where(
          (r) =>
              !planned.contains(r.id) &&
              (plan.mealTypes.isEmpty ||
                  r.mealTypes.any(plan.mealTypes.contains)),
        )
        .toList();
    final matching = (swaps.isNotEmpty ? swaps : tagged)
      ..sort(
        (a, b) => a.estCostFor(portions).compareTo(b.estCostFor(portions)),
      );
    if (matching.isEmpty) {
      return (
        text: 'I don’t have ${tag.label} recipes that fit your allergies yet.',
        recipeIds: const [],
      );
    }
    final notTagged = [
      for (final meal in plan.meals)
        if (recipeById(meal.recipeId) case final r?
            when !r.dietTags.contains(tag))
          r.title,
    ];
    final planNote = notTagged.isEmpty
        ? 'Everything in your plan is already ${tag.label}.'
        : '${_list(notTagged)} in your plan '
              '${notTagged.length == 1 ? 'isn’t' : 'aren’t'} tagged '
              '${tag.label}.';
    final ids = _ids(matching);
    return (
      text:
          '$planNote Here ${ids.length == 1 ? 'is a' : 'are ${ids.length}'} '
          '${tag.label} ${ids.length == 1 ? 'dish' : 'dishes'} you could '
          'swap in.$allergyNote',
      recipeIds: ids,
    );
  }

  // An ingredient, e.g. "What can I cook with chicken?".
  for (final ingredient in _ingredients) {
    // Whole words, so "egg" doesn't match "eggplant".
    final word = RegExp('\\b$ingredient(?:s|es)?\\b');
    if (!word.hasMatch(text)) continue;
    final matching = pool
        .where(
          (r) => r.ingredients.any((i) => word.hasMatch(i.name.toLowerCase())),
        )
        .toList();
    if (matching.isEmpty) {
      return (
        text:
            'None of the recipes I know use $ingredient and fit your diet '
            'and allergies. Here are two other ideas.',
        recipeIds: _ids(pool),
      );
    }
    final picks = matching.take(2).toList();
    return (
      text:
          'With $ingredient you could cook ${_list([for (final r in picks) r.title])}.'
          '$allergyNote',
      recipeIds: _ids(picks),
    );
  }

  // Cheap meals, e.g. "Cheap ulam for 4".
  if (RegExp(r'cheap|budget|save|afford|low cost|ulam').hasMatch(text)) {
    final mains =
        pool
            .where(
              (r) =>
                  r.mealTypes.contains(MealType.lunch) ||
                  r.mealTypes.contains(MealType.dinner),
            )
            .toList()
          ..sort(
            (a, b) => a.estCostFor(portions).compareTo(b.estCostFor(portions)),
          );
    final picks = (mains.isNotEmpty ? mains : pool).take(2).toList();
    final costs = [
      for (final r in picks)
        '${r.title} (${formatApproxPeso(r.estCostFor(portions))})',
    ];
    return (
      text: 'Budget-friendly ulam for $portions: ${_list(costs)}.$allergyNote',
      recipeIds: _ids(picks),
    );
  }

  // Anything else: two picks near the per-meal budget.
  final target = plan.perMealTarget;
  final sorted = [...pool]
    ..sort(
      (a, b) => (a.estCostFor(portions) - target).abs().compareTo(
        (b.estCostFor(portions) - target).abs(),
      ),
    );
  return (
    text:
        'Here are two Filipino dishes that fit your plan. Try asking for '
        'cheap meals, an ingredient you have, or a diet like Halal.',
    recipeIds: _ids(sorted),
  );
}

/// "for 4", "4 people", "4 portions" → 4.
int? _portionsIn(String text) {
  final match = RegExp(
    r'for (\d{1,2})\b|(\d{1,2}) (?:people|persons|portions|servings)',
  ).firstMatch(text);
  final value = int.tryParse(match?.group(1) ?? match?.group(2) ?? '');
  return value == null || value < 1 ? null : value.clamp(1, 20);
}

List<String> _ids(List<Recipe> recipes) => [
  for (final r in recipes.take(2)) r.id,
];

/// "A", "A and B", "A, B and C".
String _list(List<String> items) => switch (items.length) {
  0 => '',
  1 => items.single,
  _ => '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}',
};
