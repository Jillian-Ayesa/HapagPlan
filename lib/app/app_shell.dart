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
        body: _TabFade(
          index: navigationShell.currentIndex,
          child: navigationShell,
        ),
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

/// Fades the tab content in, with a slight rise, whenever [index] changes.
/// The child itself is kept, so each tab keeps its state.
class _TabFade extends StatefulWidget {
  const _TabFade({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(_TabFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
