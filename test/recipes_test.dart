import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/widgets/recipe_feature_card.dart';
import 'package:hapag_plan/core/widgets/recipe_grid_card.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/recipes/application/recipe_browser_provider.dart';
import 'package:hapag_plan/features/recipes/presentation/recipes_screen.dart';

const _halalNoSoy = UserProfile(
  name: 'Ana',
  householdSize: 4,
  dietTags: [DietTag.halal],
  allergens: [Allergen.soy],
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('recipe filters', () {
    late ProviderContainer container;
    List<Recipe> results() => container.read(filteredRecipesProvider);
    RecipeFiltersNotifier filters() =>
        container.read(recipeFiltersProvider.notifier);

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('allergens are always excluded, even with no other filters', () {
      container.read(savedProfileProvider.notifier).save(_halalNoSoy);
      filters().reset();
      expect(results(), isNotEmpty);
      expect(results().any((r) => r.allergens.contains(Allergen.soy)), isFalse);
    });

    test('diet tags start from the profile', () {
      container.read(savedProfileProvider.notifier).save(_halalNoSoy);
      expect(container.read(recipeFiltersProvider).dietTags, {DietTag.halal});
      expect(
        results().every((r) => r.dietTags.contains(DietTag.halal)),
        isTrue,
      );
    });

    test('chips, search, cost and time narrow the list', () {
      filters().setChip(RecipeChip.sabaw);
      expect(
        results().every((r) => r.category == RecipeCategory.sabaw),
        isTrue,
      );

      filters()
        ..setChip(RecipeChip.all)
        ..setQuery('ADOBO');
      expect(results().map((r) => r.id), ['chicken_adobo']);

      filters()
        ..setQuery('')
        ..applySheet(
          const RecipeFilters(maxCostPerServing: 40, maxMinutes: 45),
        );
      expect(results(), isNotEmpty);
      for (final r in results()) {
        expect(r.estCostPerServing, lessThanOrEqualTo(40));
        expect(r.totalMinutes, lessThanOrEqualTo(45));
      }
      expect(container.read(recipeFiltersProvider).sheetFilterCount, 2);
    });

    test('recommended fits diet and budget, closest to target', () {
      final plan = container.read(mealPlanProvider);
      final pick = container.read(recommendedRecipeProvider)!;
      final target = plan.perMealTarget;
      expect(pick.estCostFor(plan.portions), lessThanOrEqualTo(target * 1.15));
      for (final r in results()) {
        expect(
          (pick.estCostFor(plan.portions) - target).abs(),
          lessThanOrEqualTo((r.estCostFor(plan.portions) - target).abs()),
        );
      }
    });

    test('favourites toggle', () {
      final favs = container.read(favoriteRecipesProvider.notifier);
      favs.toggle('pinakbet');
      expect(container.read(favoriteRecipesProvider), {'pinakbet'});
      favs.toggle('pinakbet');
      expect(container.read(favoriteRecipesProvider), isEmpty);
    });
  });

  group('recipes screen', () {
    Future<ProviderContainer> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/recipes',
        routes: [
          GoRoute(
            path: '/recipes',
            builder: (_, _) => const Scaffold(body: RecipesScreen()),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    Text('detail ${state.pathParameters['id']}'),
              ),
            ],
          ),
          GoRoute(path: '/assistant', builder: (_, _) => const Text('ai')),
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

    testWidgets('shows chips, a recommendation and the grid', (tester) async {
      await pump(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Recipes'), findsOneWidget);
      for (final chip in RecipeChip.values) {
        expect(find.text(chip.label), findsOneWidget);
      }
      expect(find.text('Recommended for You'), findsOneWidget);
      expect(find.byType(RecipeFeatureCard), findsOneWidget);
      expect(find.text('Popular Recipes'), findsOneWidget);
      expect(find.byType(RecipeGridCard), findsWidgets);
    });

    testWidgets('chip, heart and tap to open', (tester) async {
      final container = await pump(tester);

      // The chip row scrolls sideways; Sabaw starts off screen.
      await tester.ensureVisible(find.text('Sabaw'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sabaw'));
      await tester.pumpAndSettle();
      final sabaw = mockRecipes
          .where((r) => r.category == RecipeCategory.sabaw)
          .map((r) => r.title);
      expect(sabaw, isNotEmpty);
      for (final title in sabaw) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Chicken Adobo'), findsNothing);

      await tester.tap(find.byTooltip('Add to favourites').first);
      await tester.pump();
      expect(container.read(favoriteRecipesProvider), hasLength(1));
      expect(find.byTooltip('Remove from favourites'), findsOneWidget);

      await tester.tap(find.text(sabaw.first));
      await tester.pumpAndSettle();
      expect(find.textContaining('detail '), findsOneWidget);
    });

    testWidgets('filter sheet applies, and empty state clears', (tester) async {
      final container = await pump(tester);

      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Hide recipes with my allergens'), findsOneWidget);
      // The allergen rule is locked on.
      // The allergen rule is locked on; there is no switch to turn it off.
      expect(find.text('Always on'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);

      await tester.tap(find.text('Vegan'));
      await tester.pump();
      final vegan = mockRecipes.where(
        (r) => r.dietTags.contains(DietTag.vegan),
      );
      expect(find.text('Show ${vegan.length} recipes'), findsOneWidget);
      await tester.tap(find.text('Show ${vegan.length} recipes'));
      await tester.pumpAndSettle();

      expect(container.read(recipeFiltersProvider).dietTags, {DietTag.vegan});
      expect(find.byTooltip('Filters, 1 on'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'no such dish');
      await tester.pump();
      expect(find.text('No recipes match'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Popular Recipes'), findsOneWidget);
      expect(container.read(recipeFiltersProvider).sheetFilterCount, 0);
    });
  });
}
