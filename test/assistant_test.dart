import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/widgets/recipe_grid_card.dart';
import 'package:hapag_plan/data/mock/mock_plan.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/features/assistant/application/assistant_provider.dart';
import 'package:hapag_plan/features/assistant/application/mock_assistant.dart';
import 'package:hapag_plan/features/assistant/presentation/assistant_screen.dart';

AssistantReply reply(
  String prompt, {
  List<Allergen> allergens = const [],
  List<DietTag> dietTags = const [],
}) {
  final profile = mockUserProfile.copyWith(
    allergens: allergens,
    dietTags: dietTags,
  );
  return mockAssistantReply(
    prompt: prompt,
    safe: [
      for (final r in mockRecipes)
        if (!r.containsAnyAllergen(allergens)) r,
    ],
    profile: profile,
    plan: mockMealPlan,
    recipeById: findMockRecipe,
  );
}

const _profile = UserProfile(name: 'Ana', householdSize: 4);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('mock assistant', () {
    test('cheap ulam: the two cheapest mains for the asked portions', () {
      final r = reply('Cheap ulam for 4');
      expect(r.recipeIds, ['ginisang_monggo', 'tortang_talong']);
      expect(r.text, contains('for 4'));
      expect(r.text, contains('approx. ₱120'));

      expect(reply('cheap ulam for 6').text, contains('approx. ₱180'));
    });

    test('never suggests a recipe with a selected allergen', () {
      const prompts = [
        ...assistantSuggestions,
        'eggplant',
        'something nice',
        'vegan please',
      ];
      for (final allergen in Allergen.values) {
        for (final prompt in prompts) {
          for (final id in reply(prompt, allergens: [allergen]).recipeIds) {
            expect(
              findMockRecipe(id)!.allergens,
              isNot(contains(allergen)),
              reason: '"$prompt" with $allergen suggested $id',
            );
          }
        }
      }
      final r = reply('Cheap ulam for 4', allergens: [Allergen.eggs]);
      expect(r.recipeIds, ['ginisang_monggo', 'lumpiang_gulay']);
      expect(r.text, contains('skip your allergens (eggs)'));
    });

    test('an ingredient finds recipes that use it', () {
      expect(reply('What can I cook with chicken?').recipeIds, [
        'chicken_adobo',
        'tinolang_manok',
      ]);
      expect(reply('chicken', allergens: [Allergen.soy]).recipeIds, [
        'tinolang_manok',
      ]);
      // "egg" is a word of its own: eggplant recipes don't count as egg.
      for (final id in reply('I have eggplant').recipeIds) {
        expect(
          findMockRecipe(id)!.ingredients.any((i) => i.name == 'Eggplant'),
          isTrue,
        );
      }
    });

    test('a diet names the planned meals that miss it and suggests swaps', () {
      final r = reply('Make my week Halal');
      expect(
        r.text,
        startsWith(
          'Sinigang na Baboy and Pinakbet in your plan aren’t tagged Halal.',
        ),
      );
      expect(r.recipeIds, hasLength(2));
      for (final id in r.recipeIds) {
        final recipe = findMockRecipe(id)!;
        expect(recipe.dietTags, contains(DietTag.halal));
        expect(recipe.mealTypes, contains(MealType.dinner));
        expect(mockMealPlan.meals.map((m) => m.recipeId), isNot(contains(id)));
      }
    });

    test('anything else still gets two safe picks', () {
      final r = reply('hello');
      expect(r.recipeIds, hasLength(2));
      expect(r.text, contains('Try asking'));
    });
  });

  group('assistant screen', () {
    Future<ProviderContainer> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/assistant',
        routes: [
          GoRoute(
            path: '/assistant',
            builder: (_, _) => const Scaffold(body: AssistantScreen()),
          ),
          GoRoute(
            path: '/recipes/:id',
            builder: (_, state) => Text('recipe ${state.pathParameters['id']}'),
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

    // Lets the reply timer fire and the list scroll to the end.
    Future<void> waitForReply(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('intro, chips and the AI note', (tester) async {
      await pump(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Hi Ana! What are we cooking?'), findsOneWidget);
      for (final s in assistantSuggestions) {
        expect(find.text(s), findsOneWidget);
      }
      expect(find.text(AssistantScreen.disclaimer), findsOneWidget);
      expect(find.byTooltip('New chat'), findsNothing);

      // Send is off until there is text.
      final send = find.byTooltip('Send');
      await tester.tap(send);
      await tester.pump();
      expect(find.textContaining('You:'), findsNothing);
    });

    testWidgets('a chip asks, then the reply arrives after a second', (
      tester,
    ) async {
      final container = await pump(tester);
      await tester.tap(find.text('Cheap ulam for 4'));
      await tester.pump();

      expect(find.bySemanticsLabel('You: Cheap ulam for 4'), findsOneWidget);
      expect(find.bySemanticsLabel('HapagPlan is thinking'), findsOneWidget);

      // A second chip while thinking is ignored.
      await tester.tap(find.text('What can I cook with chicken?'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(container.read(assistantProvider).messages, hasLength(1));
      expect(find.byType(RecipeGridCard), findsNothing);

      await waitForReply(tester);
      expect(find.bySemanticsLabel('HapagPlan is thinking'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(r'^HapagPlan: Budget-friendly ulam')),
        findsOneWidget,
      );
      expect(find.byType(RecipeGridCard), findsNWidgets(2));
      expect(find.text('Ginisang Monggo'), findsOneWidget);

      await tester.tap(find.text('Ginisang Monggo'));
      await tester.pumpAndSettle();
      expect(find.text('recipe ginisang_monggo'), findsOneWidget);
    });

    testWidgets('typing and sending clears the field; new chat resets', (
      tester,
    ) async {
      final container = await pump(tester);
      await tester.enterText(find.byType(TextField), '  chicken please  ');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.bySemanticsLabel('You: chicken please'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await waitForReply(tester);
      expect(find.text('Chicken Adobo'), findsOneWidget);
      expect(find.text('Tinolang Manok'), findsOneWidget);

      // An allergy added later hides that card in the old reply.
      container
          .read(savedProfileProvider.notifier)
          .save(_profile.copyWith(allergens: [Allergen.soy]));
      await tester.pumpAndSettle();
      expect(find.text('Chicken Adobo'), findsNothing);
      expect(
        find.text(
          'One suggestion is hidden because it has one of your allergens.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('New chat'));
      await tester.pumpAndSettle();
      expect(container.read(assistantProvider).messages, isEmpty);
      expect(find.text('Hi Ana! What are we cooking?'), findsOneWidget);
    });

    testWidgets('new chat cancels a pending reply', (tester) async {
      final container = await pump(tester);
      await tester.tap(find.text('What can I cook with chicken?'));
      await tester.pump();
      await tester.tap(find.byTooltip('New chat'));
      await waitForReply(tester);
      expect(container.read(assistantProvider).messages, isEmpty);
    });
  });
}
