import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/widgets/ai_search_bar.dart';
import 'package:hapag_plan/core/widgets/floating_nav_bar.dart';
import 'package:hapag_plan/core/widgets/meal_plan_card.dart';
import 'package:hapag_plan/core/widgets/primary_pill_button.dart';
import 'package:hapag_plan/features/home/presentation/home_screen.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/onboarding/application/onboarding_provider.dart';
import 'package:hapag_plan/features/onboarding/presentation/splash_screen.dart';
import 'package:hapag_plan/main.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('splash, onboarding, then into the tabbed shell', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: HapagPlanApp()));
    expect(find.text('HapagPlan'), findsOneWidget);

    // Tests never report a rasterized frame, so the splash timer starts
    // after the fallback, then runs its full duration.
    await tester.pump(SplashScreen.firstFrameFallback);
    await tester.pump(SplashScreen.duration ~/ 2);
    expect(find.text('HapagPlan'), findsOneWidget);
    await tester.pump(SplashScreen.duration);
    await tester.pumpAndSettle();

    // Step 1: Next stays disabled until a name is entered.
    expect(find.text('1 of 3'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.tap(find.byTooltip('more household size'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Step 2: pick a diet tag and an allergen.
    expect(find.text('2 of 3'), findsOneWidget);
    expect(
      find.text('Always check product packaging for allergens'),
      findsOneWidget,
    );
    await tester.tap(find.text('Halal'));
    await tester.tap(find.text('Shellfish'));
    await tester.pump();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HapagPlanApp)),
    );
    final answers = container.read(onboardingProvider);
    expect(answers.name, 'Ana');
    expect(answers.householdSize, 5);
    expect(answers.dietTags, {DietTag.halal});
    expect(answers.allergens, {Allergen.shellfish});

    // Step 3: weekly budget range. Starts at ₱1,500–₱2,500.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.text('What’s your weekly budget?'), findsOneWidget);
    expect(find.text('Quick picks'), findsNothing);
    final minField = find.widgetWithText(TextField, '1500');
    final maxField = find.widgetWithText(TextField, '2500');
    expect(minField, findsOneWidget);
    expect(maxField, findsOneWidget);

    // A Max below Min shows an error and turns Finish off.
    await tester.enterText(maxField, '900');
    await tester.pump();
    expect(find.text('Must be more than Min'), findsOneWidget);
    expect(find.textContaining('per person a day'), findsNothing);
    expect(container.read(onboardingProvider).hasValidBudget, isFalse);
    final finish = find.widgetWithText(PrimaryPillButton, 'Finish');
    expect(tester.widget<PrimaryPillButton>(finish).onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, '1500'), '1000');
    await tester.enterText(find.widgetWithText(TextField, '900'), '1500');
    await tester.pump();
    expect(container.read(onboardingProvider).budgetMin, 1000);
    expect(container.read(onboardingProvider).budgetMax, 1500);
    // 5 people: ₱1,000 / 7 / 5 ≈ ₱29.
    expect(
      find.text('That’s approx. ₱29–₱43 per person a day for 5 people.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Finish'));
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingNavBar), findsOneWidget);

    // The budget is saved and becomes this week's budget.
    final saved = container.read(savedProfileProvider)!;
    expect(saved.weeklyBudgetMin, 1000);
    expect(saved.weeklyBudgetMax, 1500);
    expect(container.read(mealPlanProvider).budgetMin, 1000);
    expect(container.read(mealPlanProvider).budgetMax, 1500);

    // Home greets the onboarded user and summarises the mock week.
    expect(find.text('Hello, Ana 👋'), findsOneWidget);
    expect(find.text('This Week at a Glance'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Weekly budget: approx\. ₱')),
      findsOne,
    );

    // The search bar is a shortcut to the assistant tab.
    await tester.tap(find.byType(AiSearchBar));
    await tester.pumpAndSettle();
    expect(find.text('Ask HapagPlan'), findsOneWidget);
    expect(find.text('Hi Ana! What are we cooking?'), findsOneWidget);

    // Switch tabs with the floating bar (tooltips carry the labels).
    await tester.tap(find.byTooltip('Recipes'));
    await tester.pumpAndSettle();
    expect(find.text('Popular Recipes'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'adobo');
    await tester.pumpAndSettle();
    expect(find.text('Chicken Adobo'), findsOneWidget);

    // Cooking mode is full screen, so the bar is hidden.
    await tester.tap(find.text('Chicken Adobo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start cooking'));
    await tester.pumpAndSettle();
    expect(find.text('Gather everything for 5 portions.'), findsOneWidget);
    expect(find.byType(FloatingNavBar).hitTestable(), findsNothing);

    await tester.tap(find.byTooltip('Close cooking mode'));
    await tester.pumpAndSettle();
    expect(find.text('Chicken Adobo'), findsOneWidget);
  });

  testWidgets('home fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (context, child) => Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Hello, Ana 👋'), findsOneWidget);
    expect(find.byType(MealPlanCard), findsWidgets);
  });

  test('onboarding notifier toggles answers and clamps household size', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(onboardingProvider.notifier);

    expect(container.read(onboardingProvider).hasName, isFalse);
    notifier.setName('  ');
    expect(container.read(onboardingProvider).hasName, isFalse);
    notifier.setName('Ana');
    expect(container.read(onboardingProvider).hasName, isTrue);

    notifier.setHouseholdSize(20);
    expect(container.read(onboardingProvider).householdSize, 10);
    notifier.setHouseholdSize(0);
    expect(container.read(onboardingProvider).householdSize, 1);

    notifier
      ..toggleAllergen(Allergen.eggs)
      ..toggleAllergen(Allergen.soy)
      ..toggleAllergen(Allergen.eggs);
    expect(container.read(onboardingProvider).allergens, {Allergen.soy});

    final profile = container.read(onboardingProvider).toUserProfile();
    expect(profile.name, 'Ana');
    expect(profile.allergens, [Allergen.soy]);
    expect(profile.weeklyBudgetMin, UserProfile.defaultBudgetMin);
    expect(profile.weeklyBudgetMax, UserProfile.defaultBudgetMax);

    // Budget: typed values are checked; a bad range blocks nothing saved.
    notifier.setBudget(2000, 1800);
    expect(
      container.read(onboardingProvider).budgetErrors.max,
      'Must be more than Min',
    );
    expect(container.read(onboardingProvider).hasValidBudget, isFalse);
    expect(
      container.read(onboardingProvider).toUserProfile().weeklyBudgetMin,
      UserProfile.defaultBudgetMin,
    );
    notifier.setBudget(2500, 4000);
    final roomy = container.read(onboardingProvider).toUserProfile();
    expect((roomy.weeklyBudgetMin, roomy.weeklyBudgetMax), (2500, 4000));
  });
}
