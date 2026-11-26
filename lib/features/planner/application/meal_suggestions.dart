import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/ai_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/ai/ai_service.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../../grocery/application/grocery_list_provider.dart';
import 'plan_setup_provider.dart';

/// Mock stand-in for the AI planner: ranks allergen-safe recipes by how
/// close they are to the per-meal budget and explains each pick in a line.
/// Replace with real AI calls later; screens only use this API.

/// Budget per planned meal in PHP: the middle of the weekly range divided
/// by the number of slots.
double perMealTarget(MealPlan plan) => plan.perMealTarget;

/// Recipes from [safe] that suit [mealType], closest to [target] first.
/// Prefers recipes with all of [dietTags]; falls back to any safe recipe
/// for the meal type when none match.
List<Recipe> rankForSlot({
  required List<Recipe> safe,
  required MealType mealType,
  required int portions,
  required double target,
  List<DietTag> dietTags = const [],
}) {
  final forMeal = safe.where((r) => r.mealTypes.contains(mealType)).toList();
  final matching = forMeal.where((r) => r.hasAllDietTags(dietTags)).toList();
  return sortByTarget(
    matching.isNotEmpty ? matching : forMeal,
    portions: portions,
    target: target,
  );
}

/// Sorts [recipes] by how far their cost for [portions] is from [target].
List<Recipe> sortByTarget(
  Iterable<Recipe> recipes, {
  required int portions,
  required double target,
}) {
  double gap(Recipe r) => (r.estCostFor(portions) - target).abs();
  return [...recipes]..sort((a, b) {
    final byGap = gap(a).compareTo(gap(b));
    return byGap != 0 ? byGap : a.title.compareTo(b.title);
  });
}

/// One-line explanation for an AI pick.
String aiReasonFor(
  Recipe recipe, {
  required int portions,
  required double target,
}) {
  final cost = recipe.estCostFor(portions);
  final costText = '${formatApproxPeso(cost)} for $portions';
  final targetText = formatPeso(roundApprox(target));
  final quick = recipe.totalMinutes <= 30
      ? ' Ready in ${formatMinutes(recipe.totalMinutes)}.'
      : '';

  if (target <= 0) return 'A family favourite at $costText.$quick';
  if (cost <= target * 0.85) {
    return 'Budget-friendly at $costText, under your $targetText '
        'per-meal target.$quick';
  }
  if (cost <= target * 1.15) {
    return 'Right on your $targetText per-meal target at $costText.$quick';
  }
  return 'A treat at $costText; cheaper meals balance the week.$quick';
}

/// Builds a plan from the setup answers. With [withAi], every slot gets an
/// AI pick that avoids repeats; otherwise all slots start empty.
MealPlan generatePlan({
  required PlanSetupState setup,
  required List<Recipe> safe,
  required DateTime weekStartDate,
  required bool withAi,
  List<DietTag> dietTags = const [],
}) {
  final empty = MealPlan(
    weekStartDate: weekStartDate,
    cookingDays: [...setup.days]..sort((a, b) => a.index - b.index),
    mealTypes: [...setup.mealTypes]..sort((a, b) => a.index - b.index),
    budgetMin: (setup.budgetMin ?? 0).toDouble(),
    budgetMax: (setup.budgetMax ?? 0).toDouble(),
    portions: setup.portions,
    meals: const [],
  );
  if (!withAi) return empty;

  final target = perMealTarget(empty);
  final uses = <String, int>{};
  final meals = <PlannedMeal>[];
  for (final slot in empty.slots) {
    final ranked = rankForSlot(
      safe: safe,
      mealType: slot.mealType,
      portions: setup.portions,
      target: target,
      dietTags: dietTags,
    );
    if (ranked.isEmpty) continue;
    // Least-used recipe first, then closest to the target.
    final pick = ranked.reduce(
      (best, r) => (uses[r.id] ?? 0) < (uses[best.id] ?? 0) ? r : best,
    );
    uses[pick.id] = (uses[pick.id] ?? 0) + 1;
    meals.add(
      PlannedMeal(
        day: slot.day,
        mealType: slot.mealType,
        recipeId: pick.id,
        portions: setup.portions,
        source: MealSource.ai,
        aiReason: aiReasonFor(pick, portions: setup.portions, target: target),
      ),
    );
  }
  return empty.copyWith(meals: meals);
}

/// A new AI pick for [slot]: the next recipe in the ranking after the
/// current one, skipping recipes already used elsewhere in the plan when
/// possible. Returns null when nothing suits the slot.
PlannedMeal? swapFor({
  required MealPlan plan,
  required PlanSlot slot,
  required List<Recipe> safe,
  List<DietTag> dietTags = const [],
}) {
  final current = plan.mealAt(slot);
  final portions = current?.portions ?? plan.portions;
  final target = perMealTarget(plan);
  final ranked = rankForSlot(
    safe: safe,
    mealType: slot.mealType,
    portions: portions,
    target: target,
    dietTags: dietTags,
  );
  if (ranked.isEmpty) return null;

  final usedElsewhere = {
    for (final m in plan.meals)
      if (m.slot != slot) m.recipeId,
  };
  final start = ranked.indexWhere((r) => r.id == current?.recipeId) + 1;
  final rotated = [...ranked.skip(start), ...ranked.take(start)];
  final pick = rotated.firstWhere(
    (r) => r.id != current?.recipeId && !usedElsewhere.contains(r.id),
    orElse: () => rotated.firstWhere(
      (r) => r.id != current?.recipeId,
      orElse: () => rotated.first,
    ),
  );

  return PlannedMeal(
    day: slot.day,
    mealType: slot.mealType,
    recipeId: pick.id,
    portions: portions,
    source: MealSource.ai,
    aiReason: aiReasonFor(pick, portions: portions, target: target),
  );
}

/// Puts [picks] into the empty slots of [plan]. A pick is dropped when its
/// slot isn't in the plan or is already filled, or its recipe isn't in
/// [safe] or doesn't suit the meal type (allergens are never left to the
/// AI). Slots still empty get the least-used built-in pick.
MealPlan fillWithAiPicks({
  required MealPlan plan,
  required List<AiPick> picks,
  required List<Recipe> safe,
  List<DietTag> dietTags = const [],
}) {
  final byId = {for (final r in safe) r.id: r};
  final slots = plan.slots.toSet();
  final meals = <PlanSlot, PlannedMeal>{};
  for (final pick in picks) {
    final slot = PlanSlot(pick.day, pick.mealType);
    final recipe = byId[pick.recipeId];
    if (!slots.contains(slot) || meals.containsKey(slot)) continue;
    if (recipe == null || !recipe.mealTypes.contains(slot.mealType)) continue;
    meals[slot] = PlannedMeal(
      day: slot.day,
      mealType: slot.mealType,
      recipeId: recipe.id,
      portions: plan.portions,
      source: MealSource.ai,
      aiReason: pick.reason.isNotEmpty
          ? pick.reason
          : aiReasonFor(
              recipe,
              portions: plan.portions,
              target: plan.perMealTarget,
            ),
    );
  }

  final uses = <String, int>{};
  for (final m in meals.values) {
    uses[m.recipeId] = (uses[m.recipeId] ?? 0) + 1;
  }
  final target = plan.perMealTarget;
  for (final slot in plan.slots) {
    if (meals.containsKey(slot)) continue;
    final ranked = rankForSlot(
      safe: safe,
      mealType: slot.mealType,
      portions: plan.portions,
      target: target,
      dietTags: dietTags,
    );
    if (ranked.isEmpty) continue;
    final pick = ranked.reduce(
      (best, r) => (uses[r.id] ?? 0) < (uses[best.id] ?? 0) ? r : best,
    );
    uses[pick.id] = (uses[pick.id] ?? 0) + 1;
    meals[slot] = PlannedMeal(
      day: slot.day,
      mealType: slot.mealType,
      recipeId: pick.id,
      portions: plan.portions,
      source: MealSource.ai,
      aiReason: aiReasonFor(pick, portions: plan.portions, target: target),
    );
  }

  return plan.copyWith(meals: [for (final slot in plan.slots) ?meals[slot]]);
}

/// Monday of the current week.
DateTime thisWeeksMonday([DateTime? now]) {
  final today = now ?? DateTime.now();
  return DateTime(today.year, today.month, today.day - (today.weekday - 1));
}

/// What [PlanActions.deletePlan] removed, for undo.
typedef PlanSnapshot = ({MealPlan plan, GroceryChecks checks});

/// Actions on the active plan that need the user's safe recipes.
final planActionsProvider = Provider<PlanActions>(PlanActions.new);

class PlanActions {
  PlanActions(this._ref);

  final Ref _ref;

  List<Recipe> get _safe => _ref.read(safeRecipesProvider);
  List<DietTag> get _dietTags => _ref.read(userProfileProvider).dietTags;

  /// Replaces the active plan with one built from [setup].
  void createFromSetup(PlanSetupState setup, {required bool withAi}) {
    _ref
        .read(mealPlanProvider.notifier)
        .replace(
          generatePlan(
            setup: setup,
            safe: _safe,
            weekStartDate: thisWeeksMonday(),
            withAi: withAi,
            dietTags: _dietTags,
          ),
        );
  }

  /// Replaces the active plan with real AI picks for [setup]. Every pick
  /// is checked here against the user's safe recipes and the slot's meal
  /// type; slots the AI skipped get a built-in pick. When the AI can't be
  /// reached, the whole plan uses built-in picks and this returns true.
  Future<bool> createWithAi(PlanSetupState setup) async {
    final ai = _ref.read(aiServiceProvider);
    final safe = _safe;
    final dietTags = _dietTags;
    final empty = generatePlan(
      setup: setup,
      safe: safe,
      weekStartDate: thisWeeksMonday(),
      withAi: false,
    );
    if (ai == null || empty.slots.isEmpty) {
      createFromSetup(setup, withAi: true);
      return ai != null;
    }

    final List<AiPick> picks;
    try {
      picks = await ai.planWeek(
        AiPlanRequest(
          slots: empty.slots,
          budgetMin: empty.budgetMin.round(),
          budgetMax: empty.budgetMax.round(),
          portions: setup.portions,
          dietTags: dietTags,
          allergens: _ref.read(userProfileProvider).allergens,
          recipes: safe,
        ),
      );
    } on AiUnavailable {
      createFromSetup(setup, withAi: true);
      return true;
    }

    _ref
        .read(mealPlanProvider.notifier)
        .replace(
          fillWithAiPicks(
            plan: empty,
            picks: picks,
            safe: safe,
            dietTags: dietTags,
          ),
        );
    return false;
  }

  /// Gives [slot] a new AI pick. Locked slots are left alone. Returns the
  /// new recipe, or null when nothing changed.
  Recipe? swap(PlanSlot slot) {
    final plan = _ref.read(mealPlanProvider);
    if (plan.mealAt(slot)?.isLocked ?? false) return null;
    final meal = swapFor(
      plan: plan,
      slot: slot,
      safe: _safe,
      dietTags: _dietTags,
    );
    if (meal == null) return null;
    _ref.read(mealPlanProvider.notifier).setMeal(meal);
    return _ref.read(recipeByIdProvider(meal.recipeId));
  }

  /// Puts the user's own choice in [slot], keeping its lock and portions.
  void pick(PlanSlot slot, Recipe recipe) {
    final plan = _ref.read(mealPlanProvider);
    final current = plan.mealAt(slot);
    _ref
        .read(mealPlanProvider.notifier)
        .setMeal(
          PlannedMeal(
            day: slot.day,
            mealType: slot.mealType,
            recipeId: recipe.id,
            portions: current?.portions ?? plan.portions,
            source: MealSource.manual,
            isLocked: current?.isLocked ?? false,
          ),
        );
  }

  /// Replaces the meal in [slot] with [recipe] as an AI pick that explains
  /// [reason], keeping its portions. Returns false and changes nothing when
  /// the slot is empty or locked, or the recipe has one of the user's
  /// allergens.
  bool replaceWithAi(PlanSlot slot, Recipe recipe, {required String reason}) {
    final allergens = _ref.read(userProfileProvider).allergens;
    if (recipe.containsAnyAllergen(allergens)) return false;
    final current = _ref.read(mealPlanProvider).mealAt(slot);
    if (current == null || current.isLocked) return false;
    _ref
        .read(mealPlanProvider.notifier)
        .setMeal(
          PlannedMeal(
            day: slot.day,
            mealType: slot.mealType,
            recipeId: recipe.id,
            portions: current.portions,
            source: MealSource.ai,
            aiReason: reason,
          ),
        );
    return true;
  }

  /// Deletes this week's plan and its grocery ticks. Pass the result to
  /// [restorePlan] to undo.
  PlanSnapshot deletePlan() {
    final snapshot = (
      plan: _ref.read(mealPlanProvider),
      checks: _ref.read(groceryChecksProvider),
    );
    _ref.read(mealPlanProvider.notifier).clear();
    _ref.read(groceryChecksProvider.notifier).clearTicks();
    return snapshot;
  }

  /// Undoes [deletePlan].
  void restorePlan(PlanSnapshot snapshot) {
    _ref.read(mealPlanProvider.notifier).replace(snapshot.plan);
    _ref.read(groceryChecksProvider.notifier).restore(snapshot.checks);
  }

  /// Takes the meal out of [slot], locked or not. Returns the removed meal
  /// (for undo with [restoreMeal]), or null when the slot was empty.
  PlannedMeal? removeMeal(PlanSlot slot) {
    final meal = _ref.read(mealPlanProvider).mealAt(slot);
    if (meal != null) _ref.read(mealPlanProvider.notifier).clearSlot(slot);
    return meal;
  }

  /// Puts back a meal taken out with [removeMeal], unless the slot has
  /// been filled since or the recipe now has one of the user's allergens.
  void restoreMeal(PlannedMeal meal) {
    final allergens = _ref.read(userProfileProvider).allergens;
    final recipe = _ref.read(recipeByIdProvider(meal.recipeId));
    if (recipe == null || recipe.containsAnyAllergen(allergens)) return;
    if (_ref.read(mealPlanProvider).mealAt(meal.slot) != null) return;
    _ref.read(mealPlanProvider.notifier).setMeal(meal);
  }

  /// Adds [recipe] to [slot] for [portions] as the user's own pick,
  /// replacing what was there. The slot's day and meal type join the plan
  /// when they are new. Returns false and changes nothing when the slot is
  /// locked or the recipe has one of the user's allergens.
  bool addToPlan(PlanSlot slot, Recipe recipe, {required int portions}) {
    final allergens = _ref.read(userProfileProvider).allergens;
    if (recipe.containsAnyAllergen(allergens)) return false;

    final notifier = _ref.read(mealPlanProvider.notifier);
    final plan = _ref.read(mealPlanProvider);
    if (plan.mealAt(slot)?.isLocked ?? false) return false;

    if (!plan.cookingDays.contains(slot.day) ||
        !plan.mealTypes.contains(slot.mealType)) {
      notifier.replace(
        plan.copyWith(
          cookingDays: {...plan.cookingDays, slot.day}.toList()
            ..sort((a, b) => a.index - b.index),
          mealTypes: {...plan.mealTypes, slot.mealType}.toList()
            ..sort((a, b) => a.index - b.index),
        ),
      );
    }
    notifier.setMeal(
      PlannedMeal(
        day: slot.day,
        mealType: slot.mealType,
        recipeId: recipe.id,
        portions: portions,
        source: MealSource.manual,
      ),
    );
    return true;
  }
}
