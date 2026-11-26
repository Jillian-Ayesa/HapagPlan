import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/services/share_service.dart';
import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/utils/grocery_merger.dart';
import 'package:hapag_plan/data/mock/mock_providers.dart';
import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/models/models.dart';
import 'package:hapag_plan/features/grocery/application/grocery_list_provider.dart';
import 'package:hapag_plan/features/grocery/presentation/grocery_screen.dart';

class _FakeShare extends ShareService {
  _FakeShare({this.canShare = true});

  final bool canShare;
  String? shared;
  String? copied;

  @override
  Future<bool> shareText(String text, {String? subject}) async {
    if (!canShare) return false;
    shared = text;
    return true;
  }

  @override
  Future<void> copyText(String text) async => copied = text;
}

GroceryItem byName(List<GroceryItem> items, String name) => items.singleWhere(
  (i) => normalizeIngredientName(i.name) == normalizeIngredientName(name),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('grocery list', () {
    late ProviderContainer container;
    List<GroceryItem> list() => container.read(groceryListProvider);
    GrocerySummary summary() => container.read(grocerySummaryProvider);
    GroceryChecksNotifier checks() =>
        container.read(groceryChecksProvider.notifier);

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('merges shared ingredients across the planned meals', () {
      final plan = container.read(mealPlanProvider);
      final lines = plannedGroceryLines(plan, findMockRecipe);
      final garlicLines = lines.where((l) => l.name == 'Garlic').toList();
      expect(garlicLines.length, greaterThan(1), reason: 'shared in plan');

      final garlic = byName(list(), 'Garlic');
      final total = garlicLines.fold(0.0, (s, l) => s + l.quantity);
      expect(garlic.quantity, total.ceilToDouble());
      expect(garlic.unit, 'cloves');
      // One line per id.
      expect(list().map((i) => i.id).toSet(), hasLength(list().length));
    });

    test('the estimate splits the meal costs across items', () {
      expect(
        summary().estimate,
        closeTo(container.read(mealPlanEstCostProvider), 0.01),
      );
      expect(summary().left, list().length);
    });

    test('already have leaves the estimate; bought leaves the count', () {
      final garlic = byName(list(), 'Garlic');
      final before = summary();

      checks().toggleBought(garlic.id);
      expect(summary().left, before.left - 1);
      expect(summary().estimate, before.estimate);

      checks().toggleHave(garlic.id);
      expect(byName(list(), 'Garlic').alreadyHave, isTrue);
      expect(byName(list(), 'Garlic').purchased, isFalse);
      expect(summary().toBuy, before.toBuy - 1);
      expect(summary().left, before.left - 1);
      expect(
        summary().estimate,
        closeTo(before.estimate - garlic.estCost, 0.01),
      );
    });

    test('custom items merge with planned ones and can be removed', () {
      final eggplant = byName(list(), 'Eggplant');
      final id = checks().addCustom(
        name: 'eggplant',
        quantity: 2,
        unit: 'pcs',
        category: GroceryCategory.gulay,
        estCost: 30,
      );
      expect(id, eggplant.id);
      final merged = byName(list(), 'Eggplant');
      expect(merged.quantity, eggplant.quantity + 2);
      expect(merged.isCustom, isTrue);

      checks().removeCustom(id!);
      expect(byName(list(), 'Eggplant').quantity, eggplant.quantity);
      expect(
        checks().addCustom(name: '  ', category: GroceryCategory.pantry),
        isNull,
      );
    });

    test('follows the plan, so allergens never reach the list', () {
      expect(list().any((i) => i.name == 'Soy sauce'), isTrue);
      container
          .read(savedProfileProvider.notifier)
          .save(
            const UserProfile(
              name: 'Ana',
              householdSize: 4,
              allergens: [Allergen.soy],
            ),
          );
      expect(list().any((i) => i.name == 'Soy sauce'), isFalse);
    });

    test('plain text groups by section and lists what you have', () {
      final garlic = byName(list(), 'Garlic');
      final pork = list().firstWhere(
        (i) => i.category == GroceryCategory.karne,
      );
      checks()
        ..toggleHave(garlic.id)
        ..toggleBought(pork.id);
      final text = groceryListText(list(), weekLabel: 'Nov 23 – 29');

      expect(text, startsWith('HapagPlan grocery list · Nov 23 – 29'));
      expect(text, contains('approx. ₱'));
      expect(text, contains('GULAY (Vegetables & fruit)'));
      expect(text, contains('KARNE (Meat)'));
      expect(text, isNot(contains('ISDA')));
      expect(text, contains('[x] ${pork.name}'));
      expect(text, contains('[ ] Eggplant – '));
      expect(text, endsWith('Already have: Garlic'));
      expect(text, isNot(contains('[ ] Garlic')));
    });
  });

  group('grocery screen', () {
    late _FakeShare share;

    Future<ProviderContainer> pump(
      WidgetTester tester, {
      bool canShare = true,
      bool emptyPlan = false,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/grocery',
        routes: [
          GoRoute(
            path: '/grocery',
            builder: (_, _) => const Scaffold(body: GroceryScreen()),
          ),
          GoRoute(
            path: '/planner/setup',
            builder: (_, _) => const Text('setup'),
          ),
        ],
      );
      addTearDown(router.dispose);

      share = _FakeShare(canShare: canShare);
      final container = ProviderContainer(
        overrides: [shareServiceProvider.overrideWithValue(share)],
      );
      addTearDown(container.dispose);
      if (emptyPlan) {
        final notifier = container.read(mealPlanProvider.notifier);
        notifier.replace(
          container.read(mealPlanProvider).copyWith(meals: const []),
        );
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

    testWidgets('header, sections, have and bought', (tester) async {
      final container = await pump(tester);
      expect(tester.takeException(), isNull);
      final before = container.read(grocerySummaryProvider);

      expect(find.text('Grocery List'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Items left: ${before.left}, of ${before.toBuy} to buy',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Estimate: approx\. ₱')),
        findsOneWidget,
      );
      expect(find.text('Gulay'), findsOneWidget);
      expect(find.text('Isda'), findsNothing);

      await reveal(tester, find.text('Garlic'));
      await tester.tap(find.bySemanticsLabel('Already have Garlic'));
      await tester.pump();
      expect(find.textContaining('Not in estimate'), findsOneWidget);
      final afterHave = container.read(grocerySummaryProvider);
      expect(afterHave.toBuy, before.toBuy - 1);
      expect(afterHave.estimate, lessThan(before.estimate));

      await reveal(tester, find.text('Eggplant'));
      await tester.tap(find.text('Eggplant'));
      await tester.pump();
      expect(container.read(grocerySummaryProvider).bought, 1);

      await reveal(tester, find.text('Karne'));
      expect(find.text('Pantry', skipOffstage: false), findsOneWidget);
    });

    testWidgets('add a custom item, then swipe it away and undo', (
      tester,
    ) async {
      final container = await pump(tester);
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add to list'));
      await tester.pump();
      expect(find.text('Enter a name'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Item'),
        'Calamansi',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '10',
      );
      await tester.tap(find.text('Add to list'));
      await tester.pumpAndSettle();

      expect(find.text('Added Calamansi to Gulay'), findsOneWidget);
      final item = byName(container.read(groceryListProvider), 'Calamansi');
      expect((item.quantity, item.unit, item.isCustom), (10.0, 'pcs', true));

      await reveal(tester, find.text('Calamansi'));
      await tester.drag(find.text('Calamansi'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Removed Calamansi'), findsOneWidget);
      expect(
        container.read(groceryListProvider).any((i) => i.name == 'Calamansi'),
        isFalse,
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(
        container.read(groceryListProvider).any((i) => i.name == 'Calamansi'),
        isTrue,
      );
    });

    testWidgets('copy and share send plain text', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Copy list'));
      await tester.pumpAndSettle();
      expect(share.copied, startsWith('HapagPlan grocery list'));
      expect(find.text('Grocery list copied'), findsOneWidget);

      await tester.tap(find.byTooltip('Share list'));
      await tester.pumpAndSettle();
      expect(share.shared, contains('GULAY'));
    });

    testWidgets('share falls back to copying', (tester) async {
      await pump(tester, canShare: false);
      await tester.tap(find.byTooltip('Share list'));
      await tester.pumpAndSettle();
      expect(share.copied, isNotNull);
      expect(
        find.text('Couldn’t open sharing, so the list was copied'),
        findsOneWidget,
      );
    });

    testWidgets('empty plan shows a way to plan', (tester) async {
      await pump(tester, emptyPlan: true);
      expect(find.text('No groceries yet'), findsOneWidget);
      await tester.tap(find.text('Plan my week'));
      await tester.pumpAndSettle();
      expect(find.text('setup'), findsOneWidget);
    });
  });
}
