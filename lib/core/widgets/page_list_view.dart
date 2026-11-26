import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Standard scrolling page body: starts below the status bar (content never
/// scrolls under it), 20 px side gutters, and bottom padding that clears
/// the system bar, plus the floating nav bar inside the tab shell (the
/// shell uses `extendBody`, so that height is in the bottom inset).
class PageListView extends StatelessWidget {
  const PageListView({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);

    return Padding(
      padding: EdgeInsets.only(top: padding.top),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          padding.bottom + AppSpacing.xxl,
        ),
        children: children,
      ),
    );
  }
}
