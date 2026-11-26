import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/start_route.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/gradient_background.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const duration = Duration(milliseconds: 1500);

  /// Longest wait for the first rendered frame before the timer starts.
  static const firstFrameFallback = Duration(seconds: 2);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Count from the first frame actually on screen: on a slow cold start
    // the native launch screen can otherwise hide this splash entirely.
    // The fallback covers platforms (and tests) that never report it.
    Future.any([
      WidgetsBinding.instance.waitUntilFirstFrameRasterized,
      Future<void>.delayed(SplashScreen.firstFrameFallback),
    ]).then((_) {
      if (!mounted) return;
      // Then sign-in, onboarding or Home, whichever applies.
      _timer = Timer(SplashScreen.duration, () {
        if (mounted) context.go(ref.read(startRouteProvider));
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GradientBackground(
      child: Scaffold(
        body: Center(
          // Fade and rise in once.
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - t)),
                child: child,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 96),
                const SizedBox(height: AppSpacing.xxl),
                Text('HapagPlan', style: textTheme.displayMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Filipino meals, planned for your week',
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
