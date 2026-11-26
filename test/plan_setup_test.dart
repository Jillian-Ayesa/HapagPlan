import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/features/planner/application/plan_setup_provider.dart';
import 'package:hapag_plan/features/planner/presentation/plan_setup_screen.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('plan setup notifier', () {
    late ProviderContainer container;
    PlanSetupState read() => container.read(planSetupProvider);
    PlanSetupNotifier notifier() => container.read(planSetupProvider.notifier);

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('starts from the mock plan and household size', () {
      final setup = read();
      expect(DayPreset.monWedFri.matches(setup.days), isTrue);
      expect(setup.mealTypes, {MealType.dinner});
      expect(setup.portions, 4);
      expect((setup.budgetMin, setup.budgetMax), (1500, 2500));
      expect(setup.isValid, isTrue);
    });

    test('uses the saved profile household size', () {
      container
          .read(savedProfileProvider.notifier)
          .save(const UserProfile(name: 'Ana', householdSize: 6));
      expect(read().portions, 6);
    });

    test('presets and toggles', () {
      notifier().applyPreset(DayPreset.weekdays);
      expect(read().days.length, 5);
      notifier().toggleDay(DayOfWeek.friday);
      expect(DayPreset.weekdays.matches(read().days), isFalse);
      notifier()
        ..applyPreset(DayPreset.tueThu)
        ..toggleMealType(MealType.lunch);
      expect(read().mealCount, 4);
    });

    test('validates the budget', () {
      notifier().setBudget(1500, 1500);
      expect(read().budgetErrors.max, 'Must be more than Min');
      expect(read().isValid, isFalse);
      notifier().setBudget(null, 1500);
      expect(read().budgetErrors.min, 'Enter a minimum');
      notifier().setBudget(400, 12000);
      expect(read().budgetErrors.min, 'At least ₱500');
      expect(read().budgetErrors.max, 'At most ₱10,000');
      notifier().setBudget(1500, 2500);
      expect(read().budgetErrors.hasAny, isFalse);
    });

    test('needs at least one day and one meal', () {
      notifier().toggleMealType(MealType.dinner);
      expect(read().problem, 'Pick at least one meal');
      notifier().applyPreset(DayPreset.everyDay);
      for (final day in DayOfWeek.values) {
        notifier().toggleDay(day);
      }
      expect(read().problem, 'Pick at least one cooking day');
    });
  });

  group('plan setup screen', () {
    late GoRouter router;

    Future<void> pumpScreen(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      router = GoRouter(
        initialLocation: '/planner/setup',
        routes: [
          GoRoute(
            path: '/planner/setup',
            builder: (_, _) => const PlanSetupScreen(),
          ),
          GoRoute(
            path: '/planner/plan/:id',
            builder: (_, state) => Text('plan ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Scrolls the page (not the text fields) until [finder] is on screen.
    /// Items far from the current position are not built, so it searches
    /// down from the top.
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

    /// Scrolls the summary (just above the buttons) into view and checks it.
    Future<void> expectSummary(WidgetTester tester, String pattern) async {
      await reveal(tester, find.text('I’ll choose'));
      expect(find.bySemanticsLabel(RegExp(pattern)), findsOne);
    }

    Future<void> tapVisible(WidgetTester tester, String text) async {
      await reveal(tester, find.text(text));
      await tester.tap(find.text(text));
      await tester.pump();
    }

    testWidgets('live summary follows days, meals and budget', (tester) async {
      await pumpScreen(tester);
      expect(tester.takeException(), isNull);
      await expectSummary(
        tester,
        r'^3 meals this week, about ₱500 to ₱830 per meal$',
      );

      // Weekdays x lunch + dinner = 10 meals.
      await tapVisible(tester, 'Weekdays');
      await tapVisible(tester, 'Lunch');
      await expectSummary(
        tester,
        r'^10 meals this week, about ₱150 to ₱250 per meal$',
      );

      // Min above Max blocks both buttons.
      await tester.enterText(find.byType(TextField).first, '3000');
      await tester.pump();
      expect(find.text('Must be more than Min'), findsOneWidget);
      await expectSummary(tester, 'Check your weekly budget');
      final button = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Plan with AI'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('Plan with AI shows loading, then opens the plan', (
      tester,
    ) async {
      await pumpScreen(tester);
      await reveal(tester, find.text('Plan with AI'));
      await tester.tap(find.text('Plan with AI'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(PlanSetupScreen.aiDelay);
      await tester.pumpAndSettle();
      expect(find.text('plan current'), findsOneWidget);
      final plan = ProviderScope.containerOf(
        tester.element(find.text('plan current')),
      ).read(mealPlanProvider);
      expect(plan.meals, hasLength(3));
      expect(plan.meals.every((m) => m.source == MealSource.ai), isTrue);
    });

    testWidgets('I’ll choose opens the plan right away', (tester) async {
      await pumpScreen(tester);
      await reveal(tester, find.text('I’ll choose'));
      await tester.tap(find.text('I’ll choose'));
      await tester.pumpAndSettle();
      expect(find.text('plan current'), findsOneWidget);
      final plan = ProviderScope.containerOf(
        tester.element(find.text('plan current')),
      ).read(mealPlanProvider);
      expect(plan.slots, hasLength(3));
      expect(plan.meals, isEmpty);
    });
  });
}
