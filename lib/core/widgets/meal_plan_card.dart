import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'food_image.dart';
import 'glass_card.dart';
import 'info_pill.dart';

/// "Today's Plan" card: meal type pill on top, food image, title and a
/// detail line such as a time or an approx. cost.
class MealPlanCard extends StatelessWidget {
  const MealPlanCard({
    super.key,
    required this.mealTypeLabel,
    required this.title,
    required this.imageUrl,
    required this.detail,
    this.detailIcon = Icons.schedule_rounded,
    this.glowColor = AppColors.tileBlue,
    this.onTap,
  });

  /// e.g. "Dinner".
  final String mealTypeLabel;
  final String title;
  final String imageUrl;

  /// e.g. "6:30 PM" or "approx. ₱440".
  final String detail;
  final IconData? detailIcon;
  final Color glowColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      glowColor: glowColor,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          InfoPill(label: mealTypeLabel, backgroundColor: AppColors.surface),
          const SizedBox(height: AppSpacing.sm),
          FoodImage(imageUrl: imageUrl, size: 104),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              if (detailIcon != null)
                Icon(detailIcon, size: 14, color: AppColors.textMuted),
              Flexible(
                child: Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
