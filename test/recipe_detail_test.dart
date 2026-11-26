import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/planner/application/meal_suggestions.dart';
import 'package:hapag_plan/features/recipes/application/recipe_browser_provider.dart';
import 'package:hapag_plan/features/recipes/presentation/recipe_detail_screen.dart';

const _adobo = 'chicken_adobo';
const _monDinner = PlanSlot(DayOfWeek.monday, MealType.dinner);
const _satLunch = PlanSlot(DayOfWeek.saturday, MealType.lunch);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    String id = _adobo,
    UserProfile? profile,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/recipes',
      routes: [
        GoRoute(
          path: '/recipes',
          builder: (_, _) => const Text('recipe list'),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) =>
                  RecipeDetailScreen(recipeId: state.pathParameters['id']!),
            ),
          ],
        ),
        GoRoute(
          path: '/cook/:recipeId',
          builder: (_, state) =>
              Text('cooking ${state.pathParameters['recipeId']}'),
        ),
        GoRoute(path: '/planner', builder: (_, _) => const Text('planner')),
      ],
    );
    addTearDown(router.dispose);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    if (profile != null) {
      container.read(savedProfileProvider.notifier).save(profile);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    router.push('/recipes/$id');
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Finder label(String text) => find.bySemanticsLabel(text);

  testWidgets('shows the recipe with stats, allergens and steps', (
    tester,
  ) async {
    await pump(tester);
    expect(tester.takeException(), isNull);

    final recipe = findMockRecipe(_adobo)!;
    expect(find.text('Chicken Adobo'), findsOneWidget);
    expect(find.text(recipe.description), findsOneWidget);
    expect(find.text('420 kcal / serving'), findsOneWidget);
    expect(find.text('Keto'), findsOneWidget);
    expect(find.text('Halal'), findsOneWidget);

    expect(label('Prep: 25 min'), findsOneWidget);
    expect(label('Cook: 45 min'), findsOneWidget);
    expect(label('Serves: 4'), findsOneWidget);
    expect(label('Cost: approx. ₱280'), findsOneWidget);

    await reveal(tester, find.text('Allergens'));
    expect(find.text('Soy'), findsOneWidget);
    expect(find.textContaining('Contains your allergens'), findsNothing);

    await reveal(tester, find.text('Steps'));
    final steps = recipe.steps.length;
    if (steps > 3) {
      await reveal(tester, find.text('Show all $steps steps'));
      await tester.tap(find.text('Show all $steps steps'));
      await tester.pumpAndSettle();
      expect(find.text('Show fewer', skipOffstage: false), findsOneWidget);
    }
  });

  testWidgets('portions scale amounts and cost live', (tester) async {
    await pump(tester);

    // Serves opens the stepper; the screen behind updates as it changes.
    await tester.tap(label('Serves: 4'));
    await tester.pumpAndSettle();
    expect(find.text('approx. ₱280 for 4'), findsOneWidget);
    await tester.tap(find.byTooltip('more portions'));
    await tester.pump();
    await tester.tap(find.byTooltip('more portions'));
    await tester.pump();
    expect(find.text('approx. ₱420 for 6'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(label('Serves: 6'), findsOneWidget);
    expect(label('Cost: approx. ₱420'), findsOneWidget);

    // The ingredients header opens the same stepper.
    await reveal(tester, find.text('Ingredients'));
    await tester.tap(find.text('For 6 portions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('fewer portions'));
    await tester.pump();
    expect(find.text('approx. ₱350 for 5'), findsOneWidget);
    await tester.tap(find.byTooltip('more portions'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('For 6 portions'), findsOneWidget);
    expect(label('Chicken thighs and drumsticks, 1½ kg'), findsOneWidget);
    expect(label('Soy sauce, ¾ cup'), findsOneWidget);
    expect(label('Cane vinegar, ½ cup'), findsOneWidget);
    expect(label('Garlic, 15 cloves'), findsOneWidget);
    expect(label('Bay leaves (laurel), 4½ pcs'), findsOneWidget);
  });

  testWidgets('favourite toggles from the bookmark', (tester) async {
    final container = await pump(tester);
    await tester.tap(find.byTooltip('Add to favourites'));
    await tester.pump();
    expect(container.read(favoriteRecipesProvider), {_adobo});
    expect(find.byTooltip('Remove from favourites'), findsOneWidget);
  });

  testWidgets('a recipe with my allergen shows only the warning', (
    tester,
  ) async {
    await pump(
      tester,
      profile: const UserProfile(
        name: 'Ana',
        householdSize: 4,
        allergens: [Allergen.soy],
      ),
    );

    expect(find.text('Contains your allergens: Soy'), findsOneWidget);
    expect(find.text('Ingredients', skipOffstage: false), findsNothing);
    expect(find.text('Steps', skipOffstage: false), findsNothing);
    for (final text in ['Add to plan', 'Start cooking']) {
      final button = find.ancestor(
        of: find.text(text),
        matching: find.byWidgetPredicate(
          (w) => w is ButtonStyleButton && w.onPressed == null,
        ),
      );
      expect(button, findsOneWidget, reason: '$text is disabled');
    }
  });

  testWidgets('start cooking opens cooking mode', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Start cooking'));
    await tester.pumpAndSettle();
    expect(find.text('cooking chicken_adobo'), findsOneWidget);
  });

  testWidgets('add to plan picks a day and meal', (tester) async {
    final container = await pump(tester);
    container.read(mealPlanProvider.notifier).toggleLock(_monDinner);

    await tester.tap(find.text('Add to plan'));
    await tester.pumpAndSettle();
    // Only the recipe's meals are offered.
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('Breakfast'), findsNothing);

    // Wednesday dinner already has adobo; Monday dinner is locked.
    await tester.tap(find.text('Wed'));
    await tester.tap(find.text('Dinner'));
    await tester.pump();
    expect(find.text('Already in your plan'), findsOneWidget);
    await tester.tap(find.text('Mon'));
    await tester.pump();
    expect(find.text('Slot is locked'), findsOneWidget);
    await tester.tap(find.text('Slot is locked'));
    await tester.pump();
    expect(find.text('Add to plan'), findsWidgets); // sheet still open

    // Friday dinner has another recipe: replaced.
    await tester.tap(find.text('Fri'));
    await tester.pump();
    final friday = findMockRecipe(
      container
          .read(mealPlanProvider)
          .mealAt(const PlanSlot(DayOfWeek.friday, MealType.dinner))!
          .recipeId,
    )!;
    expect(find.text('Replaces ${friday.title}.'), findsOneWidget);

    // Saturday lunch is new to the plan.
    await tester.tap(find.text('Sat'));
    await tester.tap(find.text('Lunch'));
    await tester.pump();
    expect(
      find.text('Adds Saturday to your cooking days and lunch to your meals.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Add to Saturday lunch'));
    await tester.pumpAndSettle();

    expect(find.text('Added to Saturday lunch'), findsOneWidget);
    final plan = container.read(mealPlanProvider);
    final meal = plan.mealAt(_satLunch)!;
    expect(meal.recipeId, _adobo);
    expect(meal.portions, 4);
    expect(meal.source, MealSource.manual);
    expect(plan.cookingDays, contains(DayOfWeek.saturday));
    expect(plan.mealTypes, [MealType.lunch, MealType.dinner]);

    await tester.tap(find.text('View plan'));
    await tester.pumpAndSettle();
    expect(find.text('planner'), findsOneWidget);
  });

  testWidgets('unknown id shows not found', (tester) async {
    await pump(tester, id: 'nope');
    expect(find.text('Recipe not found'), findsOneWidget);
    await tester.tap(find.text('Back to recipes'));
    await tester.pumpAndSettle();
    expect(find.text('recipe list'), findsOneWidget);
  });

  group('addToPlan', () {
    late ProviderContainer container;
    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('refuses locked slots and unsafe recipes', () {
      final actions = container.read(planActionsProvider);
      final adobo = findMockRecipe(_adobo)!;
      container.read(mealPlanProvider.notifier).toggleLock(_monDinner);
      final before = container.read(mealPlanProvider).mealAt(_monDinner);
      expect(actions.addToPlan(_monDinner, adobo, portions: 2), isFalse);
      expect(container.read(mealPlanProvider).mealAt(_monDinner), before);

      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: [Allergen.soy],
            ),
          );
      expect(
        container
            .read(planActionsProvider)
            .addToPlan(_satLunch, adobo, portions: 2),
        isFalse,
      );
      expect(container.read(mealPlanProvider).mealAt(_satLunch), isNull);
    });
  });
}
