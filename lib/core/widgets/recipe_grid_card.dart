import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/formatters.dart';
import 'circle_icon_button.dart';
import 'food_image.dart';
import 'glass_card.dart';

/// Small "Popular Recipes" card: food image, heart, title and time.
class RecipeGridCard extends StatelessWidget {
  const RecipeGridCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.totalMinutes,
    this.isFavorite = false,
    this.onFavoriteTap,
    this.onTap,
    this.glowColor = AppColors.gradientLavender,
  });

  final String title;
  final String imageUrl;
  final int totalMinutes;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onTap;
  final Color glowColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      glowColor: glowColor,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Stack(
        // Passthrough keeps the heart pinned to the card's right edge.
        fit: StackFit.passthrough,
        children: [
          Column(
            children: [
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
              _TimeRow(minutes: totalMinutes),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: CircleIconButton(
              icon: isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              iconColor: isFavorite ? AppColors.danger : AppColors.text,
              tooltip: isFavorite
                  ? 'Remove from favourites'
                  : 'Add to favourites',
              size: 36,
              onPressed: onFavoriteTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.xs,
      children: [
        const Icon(
          Icons.schedule_rounded,
          size: 14,
          color: AppColors.textMuted,
        ),
        Text(
          formatMinutes(minutes),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
