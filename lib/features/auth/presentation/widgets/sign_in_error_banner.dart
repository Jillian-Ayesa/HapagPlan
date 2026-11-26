import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Why sign-in didn't work, read out as soon as it appears.
class SignInErrorBanner extends StatelessWidget {
  const SignInErrorBanner({
    super.key,
    required this.message,
    required this.icon,
    this.isWarning = false,
  });

  final String message;
  final IconData icon;

  /// Softer styling, for a cancelled sign-in.
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isWarning ? AppColors.warningSoft : AppColors.dangerSoft,
          borderRadius: AppRadius.mdAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Icon(
                icon,
                size: 20,
                color: isWarning ? AppColors.text : AppColors.danger,
              ),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
