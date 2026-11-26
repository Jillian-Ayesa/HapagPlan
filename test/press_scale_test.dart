import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hapag_plan/core/theme/app_theme.dart';
import 'package:hapag_plan/core/widgets/circle_icon_button.dart';
import 'package:hapag_plan/core/widgets/primary_pill_button.dart';
import 'package:hapag_plan/core/widgets/press_scale.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pumpApp(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    ),
  );

  double scaleOf(WidgetTester tester, Finder button) => tester
      .widget<AnimatedScale>(
        find.descendant(of: button, matching: find.byType(AnimatedScale)),
      )
      .scale;

  testWidgets('a button shrinks while pressed and still taps', (tester) async {
    var taps = 0;
    await pumpApp(
      tester,
      PrimaryPillButton(label: 'Save', onPressed: () => taps++),
    );
    final button = find.byType(PrimaryPillButton);
    expect(scaleOf(tester, button), 1);

    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    expect(scaleOf(tester, button), PressScale.cardScale);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(scaleOf(tester, button), 1);
    expect(taps, 1);
  });

  testWidgets('round buttons press deeper; drags do not press', (tester) async {
    await pumpApp(
      tester,
      CircleIconButton(icon: Icons.add, tooltip: 'Add', onPressed: () {}),
    );
    final button = find.byType(CircleIconButton);

    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    expect(scaleOf(tester, button), PressScale.iconScale);

    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(scaleOf(tester, button), 1);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('disabled buttons and reduced motion do not animate', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PrimaryPillButton(label: 'Save', onPressed: null),
    );
    expect(find.byType(AnimatedScale), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: PrimaryPillButton(label: 'Save', onPressed: () {}),
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedScale), findsNothing);
  });
}
