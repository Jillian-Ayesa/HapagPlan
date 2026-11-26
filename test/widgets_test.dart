import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/utils/formatters.dart';
import 'package:hapag_plan/core/widgets/budget_range_bar.dart';
import 'package:hapag_plan/core/widgets/glass_card.dart';
import 'package:hapag_plan/core/widgets/portion_stepper.dart';
import 'package:hapag_plan/core/widgets/recipe_feature_card.dart';
import 'package:hapag_plan/core/widgets/widget_gallery_screen.dart';

Widget _app(Widget child) => ProviderScope(
  child: MaterialApp(theme: AppTheme.light, home: child),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('formatters', () {
    test('peso amounts', () {
      expect(formatPeso(1500), '₱1,500');
      expect(formatPeso(940.4), '₱940');
      expect(formatPeso(1234567), '₱1,234,567');
      expect(formatApproxPeso(72), 'approx. ₱70');
      expect(formatApproxPeso(283), 'approx. ₱280');
      expect(formatApproxPeso(1986), 'approx. ₱1,990');
    });

    test('initials', () {
      expect(initialsOf('Ana'), 'A');
      expect(initialsOf('  ana maria  reyes '), 'AR');
      expect(initialsOf(''), '?');
    });

    test('approx rounding', () {
      expect(roundApprox(42), 40);
      expect(roundApprox(43), 45);
      expect(roundApprox(944), 940);
    });

    test('minutes', () {
      expect(formatMinutes(45), '45 min');
      expect(formatMinutes(60), '1 hr');
      expect(formatMinutes(100), '1 hr 40 min');
    });
  });

  test('budget status', () {
    expect(BudgetStatus.of(940, 1500, 2500), BudgetStatus.below);
    expect(BudgetStatus.of(1500, 1500, 2500), BudgetStatus.within);
    expect(BudgetStatus.of(2760, 1500, 2500), BudgetStatus.above);
  });

  testWidgets('portion stepper stays within 1 to 10', (tester) async {
    var value = 10;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => PortionStepper(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('more portions'));
    expect(value, 10);
    await tester.tap(find.byTooltip('fewer portions'));
    await tester.pump();
    expect(value, 9);
  });

  testWidgets('recipe feature card fills the width it is given', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: SizedBox(
            width: 360,
            child: RecipeFeatureCard(
              title: 'Tortang Talong',
              imageUrl: 'missing.jpg',
              totalMinutes: 30,
              estCost: 140,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final card = find.descendant(
      of: find.byType(RecipeFeatureCard),
      matching: find.byType(GlassCard),
    );
    expect(tester.getSize(card).width, 360);
  });

  testWidgets('gallery renders every widget without overflow on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const WidgetGalleryScreen()));
    await tester.pump();

    // Scroll to the end; any RenderFlex overflow would throw here.
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 20; i++) {
      await tester.drag(list, const Offset(0, -400));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Always check product packaging for allergens'), findsOne);
  });
}
