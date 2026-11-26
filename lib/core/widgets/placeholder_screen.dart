import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'gradient_background.dart';

/// A link button on a [PlaceholderScreen].
class PlaceholderLink {
  const PlaceholderLink(this.label, this.path, {this.replace = false});

  final String label;
  final String path;

  /// Uses `context.go` (replace the stack) instead of `context.push`.
  final bool replace;
}

/// Temporary screen that shows its name and route, with buttons to the
/// routes it links to. Replace each one with the real screen.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.route,
    this.links = const [],
  });

  final String title;
  final String route;
  final List<PlaceholderLink> links;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GradientBackground(
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          top: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: textTheme.displaySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    route,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (links.isNotEmpty) const SizedBox(height: AppSpacing.xxl),
                  for (final link in links)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: ElevatedButton(
                        onPressed: () => link.replace
                            ? context.go(link.path)
                            : context.push(link.path),
                        child: Text(link.label),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
