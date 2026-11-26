import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';

/// Paints the diagonal pastel gradient behind a screen.
///
/// The theme's scaffold background is transparent, so wrap every screen's
/// `Scaffold` in this widget:
///
/// ```dart
/// GradientBackground(child: Scaffold(...))
/// ```
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.gradientPeach,
      AppColors.gradientPink,
      AppColors.gradientLavender,
      AppColors.gradientBlue,
    ],
    stops: [0, 0.3, 0.65, 1],
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: gradient),
      child: child,
    );
  }
}
