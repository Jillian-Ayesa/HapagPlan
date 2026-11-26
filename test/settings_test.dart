import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/app/app_reset.dart';
import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/assistant/application/assistant_provider.dart';
import 'package:hapag_plan/features/onboarding/application/onboarding_provider.dart';
import 'package:hapag_plan/features/recipes/application/recipe_browser_provider.dart';
import 'package:hapag_plan/features/settings/presentation/settings_screen.dart';

const _profile = UserProfile(name: 'Ana', householdSize: 4);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('changing allergens keeps the rest of the plan', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final plan = container.read(mealPlanProvider);
    container
        .read(mealPlanProvider.notifier)
        .replace(plan.copyWith(budgetMin: 900, budgetMax: 1200));

    container
        .read(savedProfileProvider.notifier)
        .save(_profile.copyWith(allergens: [Allergen.soy]));
    final after = container.read(mealPlanProvider);
    expect(after.budgetMin, 900, reason: 'not rebuilt from the mock');
    expect(after.meals.map((m) => m.recipeId), [
      'sinigang_na_baboy',
      'pinakbet',
    ]);
  });

  test('reset clears everything the user entered', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(savedProfileProvider.notifier).save(_profile);
    container.read(onboardingProvider.notifier).setName('Ana');
    container.read(favoriteRecipesProvider.notifier).toggle('pinakbet');
    container
        .read(mealPlanProvider.notifier)
        .clearSlot(container.read(mealPlanProvider).meals.first.slot);

    resetAppData(container.invalidate);
    expect(container.read(savedProfileProvider), isNull);
    expect(container.read(onboardingProvider).name, isEmpty);
    expect(container.read(favoriteRecipesProvider), isEmpty);
    expect(container.read(mealPlanProvider).meals, hasLength(3));
    expect(container.read(assistantProvider).messages, isEmpty);
  });

  group('settings screen', () {
    Future<ProviderContainer> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/settings',
            builder: (_, _) => const Scaffold(body: SettingsScreen()),
          ),
          GoRoute(
            path: '/recipes/:id',
            builder: (_, state) => Text('recipe ${state.pathParameters['id']}'),
          ),
          GoRoute(path: '/recipes', builder: (_, _) => const Text('recipes')),
          GoRoute(
            path: '/onboarding/profile',
            builder: (_, _) => const Text('onboarding'),
          ),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(savedProfileProvider.notifier).save(_profile);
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

    UserProfile profileOf(ProviderContainer c) => c.read(userProfileProvider);

    testWidgets('sections, disclaimers and the reset button', (tester) async {
      await pump(tester);
      expect(tester.takeException(), isNull);
      for (final title in [
        'Profile',
        'Diet and allergies',
        'Favourites',
        'About and disclaimers',
      ]) {
        await reveal(tester, find.text(title));
      }
      expect(find.text('AI suggestions'), findsOneWidget);
      expect(
        find.textContaining('come from Google Gemini and may be wrong'),
        findsOneWidget,
      );
      expect(find.textContaining('check product packaging'), findsOneWidget);
      await reveal(tester, find.text('Reset app data'));
    });

    testWidgets('edit the name and household size', (tester) async {
      final container = await pump(tester);
      await tester.tap(find.text('Name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  Bea  ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(profileOf(container).name, 'Bea');
      expect(find.text('Bea'), findsOneWidget);

      await tester.tap(find.byTooltip('more household size'));
      await tester.pump();
      expect(profileOf(container).householdSize, 5);
    });

    testWidgets('diet and allergies use the onboarding pickers', (
      tester,
    ) async {
      final container = await pump(tester);
      expect(find.text('None'), findsNWidgets(2));

      await tester.tap(find.text('Allergies'));
      await tester.pumpAndSettle();
      expect(find.text('Meals with these are never suggested.'), findsOne);
      await tester.tap(find.text('Soy'));
      await tester.tap(find.text('Halal'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(profileOf(container).allergens, [Allergen.soy]);
      expect(profileOf(container).dietTags, [DietTag.halal]);
      expect(find.text('Soy'), findsOneWidget);
      expect(find.text('Halal'), findsOneWidget);
      // The plan drops the adobo (soy) and keeps the rest.
      expect(
        container.read(mealPlanProvider).meals.map((m) => m.recipeId),
        isNot(contains('chicken_adobo')),
      );
    });

    testWidgets('closing the picker without saving changes nothing', (
      tester,
    ) async {
      final container = await pump(tester);
      await tester.tap(find.text('Diet preferences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peanuts'));
      await tester.pump();
      await tester.tapAt(const Offset(20, 20)); // the scrim
      await tester.pumpAndSettle();
      expect(profileOf(container).allergens, isEmpty);
    });

    testWidgets('favourites list safe recipes and hide the rest', (
      tester,
    ) async {
      final container = await pump(tester);
      await reveal(tester, find.text('Browse recipes'));
      expect(find.textContaining('No favourites yet'), findsOneWidget);

      container.read(favoriteRecipesProvider.notifier)
        ..toggle('tinolang_manok')
        ..toggle('chicken_adobo');
      container
          .read(savedProfileProvider.notifier)
          .save(_profile.copyWith(allergens: [Allergen.soy]));
      await tester.pumpAndSettle();

      await reveal(tester, find.text('Tinolang Manok'));
      expect(find.text('Chicken Adobo'), findsNothing);
      expect(
        find.text(
          '1 favourite is hidden because it has one of your allergens.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Tinolang Manok'));
      await tester.pumpAndSettle();
      expect(find.text('recipe tinolang_manok'), findsOneWidget);
    });

    testWidgets('reset asks first, then starts setup again', (tester) async {
      final container = await pump(tester);
      container.read(favoriteRecipesProvider.notifier).toggle('pinakbet');
      await reveal(tester, find.text('Reset app data'));

      await tester.tap(find.text('Reset app data'));
      await tester.pumpAndSettle();
      expect(find.text('Reset app data?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(container.read(savedProfileProvider), isNotNull);

      await tester.tap(find.text('Reset app data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('onboarding'), findsOneWidget);
      expect(container.read(savedProfileProvider), isNull);
      expect(container.read(favoriteRecipesProvider), isEmpty);
    });
  });
}
