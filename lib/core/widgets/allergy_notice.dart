import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Reminder shown wherever allergens are filtered or ingredients are listed.
class AllergyNotice extends StatelessWidget {
  const AllergyNotice({
    super.key,
    this.message = 'Always check product packaging for allergens',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: AppColors.warning,
            ),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
