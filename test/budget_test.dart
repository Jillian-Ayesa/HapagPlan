import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/widgets/budget_range_bar.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/budget/application/budget_provider.dart';
import 'package:hapag_plan/features/budget/presentation/budget_screen.dart';
import 'package:hapag_plan/features/budget/presentation/widgets/budget_history_chart.dart';

/// The mock plan costs ₱940 (sinigang 440, adobo 280, pinakbet 220), so a
/// ₱500–₱800 range puts it ₱140 above.
void overBudget(ProviderContainer container) {
  final plan = container.read(mealPlanProvider);
  container
      .read(mealPlanProvider.notifier)
      .replace(plan.copyWith(budgetMin: 500, budgetMax: 800));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('budget status', () {
    test('says where the total sits against the range', () {
      expect(BudgetStatus.describe(1800, 1500, 2500), 'Within your range');
      expect(BudgetStatus.describe(1500, 1500, 2500), 'Within your range');
      expect(BudgetStatus.describe(940, 1500, 2500), 'Below your range');
      expect(
        BudgetStatus.describe(2763, 1500, 2500),
        'About ₱260 above your range',
      );
      // Just past the max still names an amount.
      expect(
        BudgetStatus.describe(2501, 1500, 2500),
        'About ₱5 above your range',
      );
    });
  });

  group('budget data', () {
    late ProviderContainer container;
    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('meals are listed most expensive first', () {
      final costs = container.read(plannedMealCostsProvider);
      expect(costs.map((c) => c.recipe.id), [
        'sinigang_na_baboy',
        'chicken_adobo',
        'pinakbet',
      ]);
      expect(costs.map((c) => c.cost), [440, 280, 220]);
    });

    test('four weeks: three mock weeks, then this week', () {
      final weeks = container.read(weeklyEstimatesProvider);
      final monday = container.read(mealPlanProvider).weekStartDate;
      expect(weeks, hasLength(4));
      expect(weeks.where((w) => w.isCurrent), [weeks.last]);
      expect(weeks.last.total, container.read(mealPlanEstCostProvider));
      expect(weeks.map((w) => monday.difference(w.weekStart).inDays), [
        21,
        14,
        7,
        0,
      ]);
    });

    test('cheaper swaps skip locked meals and recipes already planned', () {
      overBudget(container);
      final swaps = container.read(cheaperSwapsProvider);
      expect(swaps.map((s) => (s.current.id, s.replacement.id)), [
        ('sinigang_na_baboy', 'ginataang_kalabasa'),
        ('pinakbet', 'lumpiang_gulay'),
      ]);
      expect(swaps.first.saving, 240);
      for (final s in swaps) {
        expect(s.newCost, lessThan(s.currentCost));
      }
    });

    test('cheaper swaps never suggest an allergen', () {
      const allergens = [Allergen.shellfish, Allergen.soy];
      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: allergens,
            ),
          );
      overBudget(container);
      final swaps = container.read(cheaperSwapsProvider);
      for (final s in swaps) {
        expect(s.replacement.containsAnyAllergen(allergens), isFalse);
      }
    });

    test('history axis labels', () {
      expect(BudgetHistoryChart.axisLabel(0), '₱0');
      expect(BudgetHistoryChart.axisLabel(500), '₱500');
      expect(BudgetHistoryChart.axisLabel(2000), '₱2k');
      expect(BudgetHistoryChart.axisLabel(2500), '₱2.5k');
    });
  });

  group('budget screen', () {
    Future<ProviderContainer> pump(
      WidgetTester tester, {
      void Function(ProviderContainer)? setup,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/budget',
        routes: [
          GoRoute(
            path: '/budget',
            builder: (_, _) => const Scaffold(body: BudgetScreen()),
          ),
          GoRoute(
            path: '/recipes/:id',
            builder: (_, state) => Text('recipe ${state.pathParameters['id']}'),
          ),
          GoRoute(
            path: '/planner/setup',
            builder: (_, _) => const Text('setup'),
          ),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      setup?.call(container);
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

    Future<void> reveal(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('range, meals by cost, chart and note', (tester) async {
      await pump(tester);
      expect(tester.takeException(), isNull);

      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('Below your range'), findsOneWidget);
      expect(find.text('Ask AI for cheaper swaps'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(r'^Estimated total approx\. ₱940\. ')),
        findsOneWidget,
      );

      await reveal(tester, find.text('Pinakbet'));
      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      expect(top('Sinigang na Baboy'), lessThan(top('Chicken Adobo')));
      expect(top('Chicken Adobo'), lessThan(top('Pinakbet')));

      await reveal(tester, find.text(BudgetScreen.costNote));
      expect(find.byType(BarChart), findsOneWidget);
      expect(find.text('This week'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'last 4 weeks.*This week, approx\.')),
        findsOneWidget,
      );

      // This week starts selected; a tap in a column selects that week.
      List<int> tooltips() => [
        for (final (i, g)
            in tester
                .widget<BarChart>(find.byType(BarChart))
                .data
                .barGroups
                .indexed)
          if (g.showingTooltipIndicators.isNotEmpty) i,
      ];
      expect(tooltips(), [3]);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(BudgetScreen)),
      );
      final oldest = BudgetHistoryChart.weekLabel(
        container.read(weeklyEstimatesProvider).first,
      );
      // Just above the axis label, inside the column.
      await tester.tapAt(
        tester.getCenter(find.text(oldest)) - const Offset(0, 40),
      );
      await tester.pumpAndSettle();
      expect(tooltips(), [0]);
    });

    testWidgets('above range: ask AI, then swap all', (tester) async {
      final container = await pump(tester, setup: overBudget);
      expect(find.text('About ₱140 above your range'), findsOneWidget);

      await tester.tap(find.text('Ask AI for cheaper swaps'));
      await tester.pumpAndSettle();
      expect(find.text('Cheaper swaps'), findsOneWidget);
      expect(find.text('Ginataang Kalabasa at Sitaw'), findsOneWidget);
      expect(find.textContaining('within your range'), findsOneWidget);

      await tester.tap(find.text('Swap all 2'));
      await tester.pumpAndSettle();
      expect(find.text('Cheaper swaps'), findsNothing);
      expect(find.textContaining('Swapped 2 meals'), findsOneWidget);
      expect(find.text('Within your range'), findsOneWidget);
      expect(find.text('Ask AI for cheaper swaps'), findsNothing);

      final monday = container
          .read(mealPlanProvider)
          .mealAt(const PlanSlot(DayOfWeek.monday, MealType.dinner))!;
      expect(monday.recipeId, 'ginataang_kalabasa');
      expect(monday.source, MealSource.ai);
      expect(container.read(mealPlanEstCostProvider), 640);
    });

    testWidgets('swap one meal from the sheet', (tester) async {
      final container = await pump(tester, setup: overBudget);
      await tester.tap(find.text('Ask AI for cheaper swaps'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Swap in Lumpiang Gulay'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Swapped'), findsOneWidget);
      expect(
        container
            .read(mealPlanProvider)
            .mealAt(const PlanSlot(DayOfWeek.friday, MealType.dinner))!
            .recipeId,
        'lumpiang_gulay',
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Swapped 1 meal.'), findsOneWidget);
    });

    testWidgets('a meal opens its recipe', (tester) async {
      await pump(tester);
      await reveal(tester, find.text('Chicken Adobo'));
      await tester.tap(find.text('Chicken Adobo'));
      await tester.pumpAndSettle();
      expect(find.text('recipe chicken_adobo'), findsOneWidget);
    });

    testWidgets('empty plan shows a way to plan', (tester) async {
      await pump(
        tester,
        setup: (c) => c
            .read(mealPlanProvider.notifier)
            .replace(c.read(mealPlanProvider).copyWith(meals: const [])),
      );
      expect(find.text('No meals planned yet'), findsOneWidget);
      await tester.tap(find.text('Plan my week'));
      await tester.pumpAndSettle();
      expect(find.text('setup'), findsOneWidget);
    });
  });

  test('mock recipe titles used above exist', () {
    for (final id in ['ginataang_kalabasa', 'lumpiang_gulay']) {
      expect(findMockRecipe(id), isNotNull);
    }
  });
}
