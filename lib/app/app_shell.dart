import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/floating_nav_bar.dart';
import '../core/widgets/gradient_background.dart';

/// Hosts the five bottom-bar tabs. Each tab keeps its own navigation stack.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    // Tapping the current tab again returns it to its first screen.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    // The bar would float above the keyboard and cover the field being
    // typed in (e.g. the chat input), so it steps aside while typing.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;

    return GradientBackground(
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: typing
            ? null
            : FloatingNavBar(
                currentIndex: navigationShell.currentIndex,
                onTap: _onTap,
              ),
      ),
    );
  }
}
