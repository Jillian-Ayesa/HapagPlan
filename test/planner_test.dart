import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/grocery/application/grocery_list_provider.dart';
import 'package:hapag_plan/features/planner/application/meal_suggestions.dart';
import 'package:hapag_plan/features/planner/application/plan_setup_provider.dart';
import 'package:hapag_plan/features/planner/presentation/generated_plan_screen.dart';
import 'package:hapag_plan/features/planner/presentation/meal_picker_screen.dart';
import 'package:hapag_plan/features/planner/presentation/planner_screen.dart';
import 'package:hapag_plan/features/planner/presentation/widgets/recipe_option_card.dart';

const _monDinner = PlanSlot(DayOfWeek.monday, MealType.dinner);
const _wedDinner = PlanSlot(DayOfWeek.wednesday, MealType.dinner);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('plan slots', () {
    test('ids round-trip and bad ids are rejected', () {
      expect(_monDinner.id, 'monday-dinner');
      expect(PlanSlot.tryParse('monday-dinner'), _monDinner);
      expect(PlanSlot.tryParse('mon-dinner'), isNull);
      expect(PlanSlot.tryParse('monday'), isNull);
    });

    test('plan slots run Monday first, breakfast first', () {
      final plan = mockMealPlan().copyWith(
        cookingDays: [DayOfWeek.friday, DayOfWeek.monday],
        mealTypes: [MealType.dinner, MealType.breakfast],
      );
      expect(plan.slots.map((s) => s.id), [
        'monday-breakfast',
        'monday-dinner',
        'friday-breakfast',
        'friday-dinner',
      ]);
    });
  });

  group('plan actions', () {
    late ProviderContainer container;
    MealPlan plan() => container.read(mealPlanProvider);
    PlanActions actions() => container.read(planActionsProvider);

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('the mock plan drops meals with the user allergens', () {
      expect(plan().meals, hasLength(3));
      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: [Allergen.shellfish],
            ),
          );
      // Friday's pinakbet has shrimp paste.
      expect(plan().meals.map((m) => m.recipeId), isNot(contains('pinakbet')));
    });

    test('AI plans fill every slot with safe recipes and no repeats', () {
      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: [Allergen.soy, Allergen.shellfish],
            ),
          );
      container.read(planSetupProvider.notifier)
        ..applyPreset(DayPreset.weekdays)
        ..setPortions(3);

      actions().createFromSetup(
        container.read(planSetupProvider),
        withAi: true,
      );

      final meals = plan().meals;
      expect(meals, hasLength(5));
      // Only 4 dinners are free of soy and shellfish, so all 4 are used
      // before one repeats.
      final options = mockRecipes.where(
        (r) =>
            r.mealTypes.contains(MealType.dinner) &&
            !r.containsAnyAllergen([Allergen.soy, Allergen.shellfish]),
      );
      expect(options, hasLength(4));
      expect(meals.map((m) => m.recipeId).toSet(), hasLength(4));
      for (final meal in meals) {
        final recipe = findMockRecipe(meal.recipeId)!;
        expect(
          recipe.containsAnyAllergen([Allergen.soy, Allergen.shellfish]),
          isFalse,
        );
        expect(recipe.mealTypes, contains(MealType.dinner));
        expect(meal.source, MealSource.ai);
        expect(meal.portions, 3);
        expect(meal.aiReason, isNotEmpty);
      }
    });

    test('manual plans start empty', () {
      actions().createFromSetup(
        container.read(planSetupProvider),
        withAi: false,
      );
      expect(plan().slots, hasLength(3));
      expect(plan().meals, isEmpty);
    });

    test('swap picks a different recipe and skips locked slots', () {
      final before = plan().mealAt(_monDinner)!.recipeId;
      final swapped = actions().swap(_monDinner);
      expect(swapped, isNotNull);
      expect(plan().mealAt(_monDinner)!.recipeId, isNot(before));
      expect(plan().mealAt(_monDinner)!.source, MealSource.ai);

      // Wednesday's adobo is locked in the mock plan.
      expect(actions().swap(_wedDinner), isNull);
      expect(plan().mealAt(_wedDinner)!.recipeId, 'chicken_adobo');
    });

    test('picking keeps the lock and marks it as the user pick', () {
      actions().pick(_wedDinner, findMockRecipe('tinolang_manok')!);
      final meal = plan().mealAt(_wedDinner)!;
      expect(meal.recipeId, 'tinolang_manok');
      expect(meal.source, MealSource.manual);
      expect(meal.isLocked, isTrue);
      expect(meal.aiReason, isNull);
    });

    test('ranking puts the closest cost to the target first', () {
      final ranked = rankForSlot(
        safe: mockRecipes,
        mealType: MealType.dinner,
        portions: 4,
        target: 300,
      );
      final gaps = [for (final r in ranked) (r.estCostFor(4) - 300).abs()];
      expect(gaps, orderedEquals([...gaps]..sort()));
    });
  });

  group('planner screens', () {
    late GoRouter router;

    Future<ProviderContainer> pump(WidgetTester tester, String location) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(
            path: '/planner',
            builder: (_, _) => const Scaffold(body: PlannerScreen()),
            routes: [
              GoRoute(path: 'setup', builder: (_, _) => const Text('setup')),
              GoRoute(
                path: 'plan/:id',
                builder: (_, state) =>
                    GeneratedPlanScreen(planId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'slot/:slotId/pick',
                builder: (_, state) =>
                    MealPickerScreen(slotId: state.pathParameters['slotId']!),
              ),
            ],
          ),
          GoRoute(path: '/grocery', builder: (_, _) => const Text('grocery')),
          GoRoute(
            path: '/recipes/:id',
            builder: (_, state) => Text('recipe ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    /// Scrolls the page (not inner scrollables) until [finder] is visible.
    Future<void> reveal(WidgetTester tester, Finder finder) async {
      final page = find.byType(Scrollable).first;
      if (finder.evaluate().isEmpty) {
        tester.state<ScrollableState>(page).position.jumpTo(0);
        await tester.pump();
        await tester.scrollUntilVisible(finder, 300, scrollable: page);
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('planner tab lists the week and opens setup', (tester) async {
      await pump(tester, '/planner');
      expect(tester.takeException(), isNull);
      expect(find.text('Your week'), findsOneWidget);
      expect(find.textContaining('3 of 3 meals planned'), findsOneWidget);
      expect(find.text('Sinigang na Baboy'), findsOneWidget);
      expect(find.text('Monday'), findsOneWidget);

      await tester.tap(find.text('New plan'));
      await tester.pumpAndSettle();
      expect(find.text('setup'), findsOneWidget);
    });

    testWidgets('empty slots in the planner open the picker', (tester) async {
      final container = await pump(tester, '/planner');
      container.read(mealPlanProvider.notifier).clearSlot(_monDinner);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Add Monday dinner'));
      await tester.pumpAndSettle();
      expect(find.text('Pick a meal'), findsOneWidget);
      expect(find.text('Monday dinner · 4 portions'), findsOneWidget);
    });

    testWidgets('review: lock disables swap, swap changes the meal', (
      tester,
    ) async {
      final container = await pump(tester, '/planner/plan/current');
      expect(tester.takeException(), isNull);
      expect(find.text('Estimated total'), findsOneWidget);
      expect(find.text('AI pick'), findsWidgets);

      // Lock Monday, then Swap is disabled.
      await tester.tap(find.byTooltip('Lock Monday dinner'));
      await tester.pump();
      expect(
        container.read(mealPlanProvider).mealAt(_monDinner)!.isLocked,
        isTrue,
      );
      await tester.tap(
        find.byTooltip('Swap Monday dinner for another AI pick'),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(
        container.read(mealPlanProvider).mealAt(_monDinner)!.recipeId,
        'sinigang_na_baboy',
      );

      // Unlock and swap.
      await tester.tap(find.byTooltip('Unlock Monday dinner'));
      await tester.pump();
      await tester.tap(
        find.byTooltip('Swap Monday dinner for another AI pick'),
      );
      await tester.pump();
      expect(
        container.read(mealPlanProvider).mealAt(_monDinner)!.recipeId,
        isNot('sinigang_na_baboy'),
      );
      expect(find.textContaining('Monday dinner: '), findsOneWidget);

      await reveal(tester, find.text('Build grocery list'));
      await tester.tap(find.text('Build grocery list'));
      await tester.pumpAndSettle();
      expect(find.text('grocery'), findsOneWidget);
    });

    testWidgets('picker sorts by target, searches, and fills the slot', (
      tester,
    ) async {
      final container = await pump(tester, '/planner/plan/current');
      await tester.tap(find.byTooltip('Pick Monday dinner yourself'));
      await tester.pumpAndSettle();
      expect(find.text('Pick a meal'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Cards are ordered closest to the per-meal target first.
      final plan = container.read(mealPlanProvider);
      final target = perMealTarget(plan);
      final shown = tester
          .widgetList<RecipeOptionCard>(find.byType(RecipeOptionCard))
          .map((c) => (c.recipe.estCostFor(4) - target).abs())
          .toList();
      expect(shown, isNotEmpty);
      expect(shown, orderedEquals([...shown]..sort()));

      await tester.enterText(find.byType(TextField), 'tinola');
      await tester.pump();
      expect(find.byType(RecipeOptionCard), findsOneWidget);

      await tester.tap(find.text('Tinolang Manok'));
      await tester.pumpAndSettle();
      expect(find.text('Review your plan'), findsOneWidget);
      final meal = container.read(mealPlanProvider).mealAt(_monDinner)!;
      expect(meal.recipeId, 'tinolang_manok');
      expect(meal.source, MealSource.manual);
    });

    testWidgets('picker never lists recipes with the user allergens', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: [Allergen.soy],
            ),
          );

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const MealPickerScreen(slotId: 'monday-dinner'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Turn off the meal-type filter to show every safe recipe.
      await tester.tap(find.text('Fits dinner'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Always hidden: meals with Soy'), findsOne);
      final withSoy = mockRecipes.where(
        (r) => r.allergens.contains(Allergen.soy),
      );
      expect(withSoy, isNotEmpty);
      expect(
        find.text('${mockRecipes.length - withSoy.length} meals'),
        findsOneWidget,
      );
      for (final recipe in withSoy) {
        expect(find.text(recipe.title, skipOffstage: false), findsNothing);
      }
    });

    testWidgets('picker handles an unknown slot', (tester) async {
      await pump(tester, '/planner/slot/someday-snack/pick');
      expect(find.text('This slot isn’t in your plan'), findsOneWidget);
    });

    testWidgets('delete the week asks first, then undo brings it back', (
      tester,
    ) async {
      final container = await pump(tester, '/planner');
      final before = container.read(mealPlanProvider);

      await tester.tap(find.byTooltip('Delete this week’s plan'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this week’s plan?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(container.read(mealPlanProvider).meals, hasLength(3));

      await tester.tap(find.byTooltip('Delete this week’s plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No plan yet'), findsOneWidget);
      expect(find.byTooltip('Delete this week’s plan'), findsNothing);
      expect(container.read(mealPlanProvider).meals, isEmpty);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(container.read(mealPlanProvider).meals, before.meals);
      expect(find.text('Sinigang na Baboy'), findsOneWidget);
    });

    testWidgets('long-press a planner meal to remove it', (tester) async {
      final container = await pump(tester, '/planner');
      await tester.longPress(find.text('Sinigang na Baboy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove Monday dinner from plan'));
      await tester.pumpAndSettle();
      expect(container.read(mealPlanProvider).mealAt(_monDinner), isNull);
      expect(find.bySemanticsLabel('Add Monday dinner'), findsOneWidget);
      expect(find.textContaining('2 of 3 meals planned'), findsOneWidget);
    });

    testWidgets('review: remove works on locked meals too, with undo', (
      tester,
    ) async {
      final container = await pump(tester, '/planner/plan/current');
      container.read(mealPlanProvider.notifier).toggleLock(_monDinner);
      await tester.pump();

      await tester.tap(find.byTooltip('Remove Monday dinner from plan'));
      await tester.pumpAndSettle();
      expect(container.read(mealPlanProvider).mealAt(_monDinner), isNull);
      expect(find.text('Removed Monday dinner'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      final restored = container.read(mealPlanProvider).mealAt(_monDinner)!;
      expect(restored.recipeId, 'sinigang_na_baboy');
      expect(restored.isLocked, isTrue);
    });
  });

  group('deleting', () {
    late ProviderContainer container;
    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('delete clears meals and ticks but keeps own items', () {
      final checks = container.read(groceryChecksProvider.notifier);
      final id = container.read(groceryListProvider).first.id;
      checks
        ..toggleBought(id)
        ..addCustom(name: 'Bigas', category: GroceryCategory.pantry);
      expect(container.read(mealPlanEstCostProvider), greaterThan(0));

      final snapshot = container.read(planActionsProvider).deletePlan();
      final plan = container.read(mealPlanProvider);
      expect(plan.meals, isEmpty);
      expect(plan.slots, isEmpty);
      expect(plan.budgetMax, 2500, reason: 'kept for the next setup');
      expect(container.read(mealPlanEstCostProvider), 0);
      expect(container.read(groceryChecksProvider).bought, isEmpty);
      expect(container.read(groceryListProvider).map((i) => i.name), ['Bigas']);

      container.read(planActionsProvider).restorePlan(snapshot);
      expect(container.read(mealPlanProvider).meals, hasLength(3));
      expect(container.read(groceryChecksProvider).bought, {id});
    });

    test('undoing a removal never brings back an unsafe meal', () {
      final actions = container.read(planActionsProvider);
      // Friday's pinakbet has shrimp paste.
      const friday = PlanSlot(DayOfWeek.friday, MealType.dinner);
      final removed = actions.removeMeal(friday)!;
      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: [Allergen.shellfish],
            ),
          );
      actions.restoreMeal(removed);
      expect(container.read(mealPlanProvider).mealAt(friday), isNull);
      expect(actions.removeMeal(friday), isNull);
    });
  });
}

/// The mock plan as the app starts with it.
MealPlan mockMealPlan() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container.read(mealPlanProvider);
}
