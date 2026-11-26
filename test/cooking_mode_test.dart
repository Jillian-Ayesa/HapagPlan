import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/services/keep_screen_on.dart';
import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/cooking/application/countdown_controller.dart';
import 'package:hapag_plan/features/cooking/presentation/cooking_mode_screen.dart';

class _FakeScreen extends KeepScreenOn {
  bool on = false;
  int enables = 0;

  @override
  Future<void> enable() async {
    on = true;
    enables++;
  }

  @override
  Future<void> disable() async => on = false;
}

final _adobo = findMockRecipe('chicken_adobo')!;
List<RecipeStep> get _steps =>
    [..._adobo.steps]..sort((a, b) => a.order - b.order);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('countdown', () {
    test('formats like a kitchen timer', () {
      expect(formatCountdown(const Duration(minutes: 15)), '15:00');
      expect(formatCountdown(const Duration(seconds: 65)), '01:05');
      expect(formatCountdown(const Duration(hours: 1, minutes: 5)), '1:05:00');
      expect(
        spokenCountdown(const Duration(minutes: 9, seconds: 30)),
        '9 minutes 30 seconds',
      );
      expect(spokenCountdown(Duration.zero), '0 seconds');
    });

    testWidgets('starts, pauses, resets and stops at zero', (tester) async {
      final c = CountdownController(const Duration(seconds: 5));
      addTearDown(c.dispose);
      expect(c.hasStarted, isFalse);

      c.start();
      await tester.pump(const Duration(seconds: 2));
      expect(c.remaining, const Duration(seconds: 3));
      expect(c.isRunning, isTrue);

      c.pause();
      await tester.pump(const Duration(seconds: 2));
      expect(c.remaining, const Duration(seconds: 3));
      expect(c.hasStarted, isTrue);

      c.start();
      await tester.pump(const Duration(seconds: 10));
      expect(c.isDone, isTrue);
      expect(c.isRunning, isFalse);
      expect(c.progress, 1);

      c.reset();
      expect(c.remaining, const Duration(seconds: 5));
      expect(c.hasStarted, isFalse);
    });
  });

  group('cooking mode', () {
    late _FakeScreen screen;

    Future<void> pump(
      WidgetTester tester, {
      String location = '/cook/chicken_adobo?portions=6',
      UserProfile? profile,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/start',
        routes: [
          GoRoute(path: '/start', builder: (_, _) => const Text('start')),
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/cook/:recipeId',
            builder: (_, state) => CookingModeScreen(
              recipeId: state.pathParameters['recipeId']!,
              portions: int.tryParse(
                state.uri.queryParameters['portions'] ?? '',
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      screen = _FakeScreen();
      final container = ProviderContainer(
        overrides: [keepScreenOnProvider.overrideWithValue(screen)],
      );
      addTearDown(container.dispose);
      if (profile != null) {
        container.read(savedProfileProvider.notifier).save(profile);
      }
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      router.push(location);
      await tester.pumpAndSettle();
    }

    testWidgets('checklist, steps, swipe and done', (tester) async {
      await pump(tester);
      expect(tester.takeException(), isNull);
      expect(screen.on, isTrue);

      // Checklist, scaled to 6 portions.
      expect(find.text('Ingredients'), findsWidgets);
      expect(find.text('Gather everything for 6 portions.'), findsOneWidget);
      expect(find.text('0 of 7 ready'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Garlic'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('15 cloves'), findsOneWidget);
      await tester.tap(find.text('Garlic'));
      await tester.pump();
      expect(find.text('1 of 7 ready'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.ancestor(
                of: find.text('Garlic'),
                matching: find.byType(CheckboxListTile),
              ),
            )
            .value,
        isTrue,
      );

      // Start → step 1.
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 7'), findsOneWidget);
      expect(find.text(_steps[0].instruction), findsOneWidget);

      // Swipe forward and back.
      await tester.fling(
        find.text(_steps[0].instruction),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 7'), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 7'), findsOneWidget);

      // Next through every step; the last one says Finish.
      for (var i = 1; i < _steps.length; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Step ${i + 1} of 7'), findsOneWidget);
      }
      expect(find.text('Next'), findsNothing);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('Done! Masarap!'), findsOneWidget);

      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(screen.on, isFalse);
    });

    testWidgets('step timer starts, pauses, resets and alerts', (tester) async {
      final timed = _steps.indexWhere((s) => (s.timerSeconds ?? 0) > 0);
      expect(timed, isNonNegative, reason: 'adobo has a timed step');
      final seconds = _steps[timed].timerSeconds!;
      final full = formatCountdown(Duration(seconds: seconds));
      await pump(tester);

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      for (var i = 0; i < timed; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      expect(find.text(full), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Start'));
      await tester.pump(const Duration(seconds: 3));
      expect(
        find.text(formatCountdown(Duration(seconds: seconds - 3))),
        findsOneWidget,
      );
      expect(find.text('Running'), findsOneWidget);

      await tester.tap(find.text('Pause'));
      await tester.pump(const Duration(seconds: 2));
      expect(
        find.text(formatCountdown(Duration(seconds: seconds - 3))),
        findsOneWidget,
      );
      expect(find.text('Resume'), findsOneWidget);

      await tester.tap(find.byTooltip('Reset timer'));
      await tester.pump();
      expect(find.text(full), findsOneWidget);

      // Runs on while another step is open, then says so.
      await tester.tap(find.widgetWithText(ElevatedButton, 'Start'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      // A pill shows the running timer on the other step.
      expect(
        find.text(
          'Step ${_steps[timed].order} · ${formatCountdown(Duration(seconds: seconds))}',
        ),
        findsOneWidget,
      );
      await tester.pump(Duration(seconds: seconds));
      await tester.pumpAndSettle();
      final label = 'Step ${_steps[timed].order} timer is done';
      expect(find.text(label), findsOneWidget);
      await tester.tap(find.text('Go to step'));
      await tester.pumpAndSettle();
      expect(find.text('Step ${timed + 1} of 7'), findsOneWidget);
      expect(find.text('Time’s up!'), findsOneWidget);
      expect(find.textContaining('· done'), findsNothing);
    });

    testWidgets('closing with a running timer asks first', (tester) async {
      final timed = _steps.indexWhere((s) => (s.timerSeconds ?? 0) > 0);
      await pump(tester);
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      for (var i = 0; i < timed; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(ElevatedButton, 'Start'));
      await tester.pump();

      await tester.tap(find.byTooltip('Close cooking mode'));
      await tester.pumpAndSettle();
      expect(find.text('Stop cooking?'), findsOneWidget);
      await tester.tap(find.text('Keep cooking'));
      await tester.pumpAndSettle();
      expect(find.text('Running'), findsOneWidget);

      await tester.tap(find.byTooltip('Close cooking mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      expect(screen.on, isFalse);
    });

    testWidgets('never walks through a recipe with my allergen', (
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
      expect(find.text('Not safe for you'), findsOneWidget);
      expect(find.text('Start'), findsNothing);
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
    });

    testWidgets('portions default to the household size', (tester) async {
      await pump(tester, location: '/cook/chicken_adobo');
      expect(find.text('Gather everything for 4 portions.'), findsOneWidget);
    });
  });
}
