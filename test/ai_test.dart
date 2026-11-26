import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hapag_plan/app/ai_provider.dart';
import 'package:hapag_plan/data/ai/ai_service.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/assistant/application/assistant_provider.dart';
import 'package:hapag_plan/features/planner/application/meal_suggestions.dart';
import 'package:hapag_plan/features/planner/application/plan_setup_provider.dart';

/// Answers with whatever the test sets, and records the requests.
class FakeAiService implements AiService {
  List<AiPick> picks = const [];
  AiChatReply chatReply = (text: 'Hello!', recipeIds: const []);
  bool fail = false;
  Completer<void>? gate;

  AiPlanRequest? lastPlan;
  AiChatRequest? lastChat;

  @override
  Future<List<AiPick>> planWeek(AiPlanRequest request) async {
    lastPlan = request;
    await gate?.future;
    if (fail) throw const AiUnavailable('offline');
    return picks;
  }

  @override
  Future<AiChatReply> chat(AiChatRequest request) async {
    lastChat = request;
    await gate?.future;
    if (fail) throw const AiUnavailable('offline');
    return chatReply;
  }
}

const _profile = UserProfile(
  name: 'Ana',
  householdSize: 4,
  allergens: [Allergen.shellfish],
);

const _setup = PlanSetupState(
  days: {DayOfWeek.monday, DayOfWeek.tuesday, DayOfWeek.wednesday},
  mealTypes: {MealType.dinner},
  portions: 4,
  budgetMin: 1000,
  budgetMax: 1500,
);

AiPick _pick(DayOfWeek day, String id, [String reason = 'Good pick.']) =>
    (day: day, mealType: MealType.dinner, recipeId: id, reason: reason);

void main() {
  late FakeAiService ai;
  late ProviderContainer container;

  setUp(() {
    ai = FakeAiService();
    container = ProviderContainer(
      overrides: [aiServiceProvider.overrideWithValue(ai)],
    );
    container.read(savedProfileProvider.notifier).save(_profile);
  });
  tearDown(() => container.dispose());

  group('plan my week with AI', () {
    test('uses the AI picks and reasons', () async {
      ai.picks = [
        _pick(DayOfWeek.monday, 'chicken_adobo', 'Classic and filling.'),
        _pick(DayOfWeek.tuesday, 'ginisang_monggo', 'Cheap and healthy.'),
        _pick(DayOfWeek.wednesday, 'tinolang_manok', 'Warm soup.'),
      ];
      final fellBack = await container
          .read(planActionsProvider)
          .createWithAi(_setup);

      expect(fellBack, isFalse);
      final plan = container.read(mealPlanProvider);
      expect(plan.meals.map((m) => m.recipeId), [
        'chicken_adobo',
        'ginisang_monggo',
        'tinolang_manok',
      ]);
      expect(plan.meals.first.aiReason, 'Classic and filling.');
      expect(plan.meals.every((m) => m.source == MealSource.ai), isTrue);
      expect(plan.meals.every((m) => m.portions == 4), isTrue);
    });

    test('sends only safe recipes and no name or email', () async {
      await container.read(planActionsProvider).createWithAi(_setup);
      final request = ai.lastPlan!;
      expect(request.recipes.map((r) => r.id), isNot(contains('pinakbet')));
      expect(
        request.recipes.any((r) => r.allergens.contains(Allergen.shellfish)),
        isFalse,
      );
      expect(request.allergens, [Allergen.shellfish]);
      expect(request.slots, hasLength(3));
      expect(request.budgetMin, 1000);
      expect(request.budgetMax, 1500);
    });

    test('replaces unsafe, unknown and wrong-meal picks', () async {
      ai.picks = [
        // Shellfish: must never be used even if the AI says so.
        _pick(DayOfWeek.monday, 'pinakbet'),
        // Not in the catalog.
        _pick(DayOfWeek.tuesday, 'lechon'),
        // Breakfast only.
        _pick(DayOfWeek.wednesday, 'champorado'),
        // Not a requested slot.
        _pick(DayOfWeek.friday, 'chicken_adobo'),
      ];
      await container.read(planActionsProvider).createWithAi(_setup);

      final plan = container.read(mealPlanProvider);
      expect(plan.meals, hasLength(3));
      final safe = container.read(safeRecipesProvider).map((r) => r.id);
      for (final meal in plan.meals) {
        expect(safe, contains(meal.recipeId));
        expect(meal.recipeId, isNot(anyOf('pinakbet', 'lechon', 'champorado')));
        expect(meal.day, isNot(DayOfWeek.friday));
        expect(meal.aiReason, isNotEmpty);
      }
    });

    test('falls back to built-in picks when the AI is unavailable', () async {
      ai.fail = true;
      final fellBack = await container
          .read(planActionsProvider)
          .createWithAi(_setup);
      expect(fellBack, isTrue);
      final plan = container.read(mealPlanProvider);
      expect(plan.meals, hasLength(3));
      expect(plan.meals.map((m) => m.recipeId), isNot(contains('pinakbet')));
    });
  });

  group('assistant chat with AI', () {
    Future<void> settle() => Future<void>.delayed(Duration.zero);

    test('shows the AI text with safe cards only', () async {
      ai.chatReply = (
        text: 'Try these tonight.',
        recipeIds: ['pinakbet', 'ginisang_monggo', 'lechon'],
      );
      final notifier = container.read(assistantProvider.notifier);
      expect(notifier.send('Something with shrimp'), isTrue);
      expect(container.read(assistantProvider).isReplying, isTrue);
      await settle();

      final state = container.read(assistantProvider);
      expect(state.isReplying, isFalse);
      expect(state.messages.last.text, 'Try these tonight.');
      expect(state.messages.last.recipeIds, ['ginisang_monggo']);
      expect(ai.lastChat!.message, 'Something with shrimp');
      expect(
        ai.lastChat!.recipes.map((r) => r.id),
        isNot(contains('pinakbet')),
      );
    });

    test('sends earlier turns as history', () async {
      final notifier = container.read(assistantProvider.notifier);
      notifier.send('First');
      await settle();
      notifier.send('Second');
      await settle();
      expect(ai.lastChat!.history.map((t) => (t.fromUser, t.text)), [
        (true, 'First'),
        (false, 'Hello!'),
      ]);
    });

    test('falls back to a built-in reply with a note', () async {
      ai.fail = true;
      container.read(assistantProvider.notifier).send('Cheap ulam for 4');
      await settle();
      final last = container.read(assistantProvider).messages.last;
      expect(last.text, startsWith(assistantFallbackPrefix));
      expect(last.recipeIds, isNotEmpty);
      expect(last.recipeIds, isNot(contains('pinakbet')));
    });

    test('new chat drops a late reply', () async {
      ai.gate = Completer<void>();
      final notifier = container.read(assistantProvider.notifier);
      notifier.send('Hello');
      notifier.clear();
      ai.gate!.complete();
      await settle();
      expect(container.read(assistantProvider).messages, isEmpty);
    });
  });
}
