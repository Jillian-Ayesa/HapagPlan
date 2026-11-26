import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/formatters.dart';
import 'circle_icon_button.dart';
import 'food_image.dart';
import 'glass_card.dart';
import 'info_pill.dart';

/// Large "Recommended for You" card: big food image, heart top-left, black
/// arrow top-right, title and small pills for time, approx. cost and a tag.
class RecipeFeatureCard extends StatelessWidget {
  const RecipeFeatureCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.totalMinutes,
    required this.estCost,
    this.tag,
    this.isFavorite = false,
    this.onFavoriteTap,
    this.onTap,
    this.glowColor = AppColors.gradientPink,
  });

  final String title;
  final String imageUrl;
  final int totalMinutes;

  /// Estimated cost in PHP; always shown as "approx. ₱".
  final double estCost;

  /// Optional diet tag or category label, e.g. "Gluten-free".
  final String? tag;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  /// Opens the recipe (card tap and arrow button).
  final VoidCallback? onTap;
  final Color glowColor;

  static const double _peek = 10;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      clipBehavior: Clip.none,
      // Passthrough keeps the card at the full width it is given.
      fit: StackFit.passthrough,
      children: [
        // The faint second card peeking out behind, as in the design.
        Positioned(
          top: 0,
          left: AppSpacing.xxl,
          right: AppSpacing.xxl,
          height: 60,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.5),
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: AppColors.glassEdge),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: _peek),
          child: GlassCard(
            glowColor: glowColor,
            onTap: onTap,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                Column(
                  children: [
                    const SizedBox(height: AppSpacing.xs),
                    FoodImage(imageUrl: imageUrl, size: 190),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      title,
                      style: textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        InfoPill(
                          icon: Icons.schedule_rounded,
                          label: formatMinutes(totalMinutes),
                        ),
                        InfoPill(label: formatApproxPeso(estCost)),
                        if (tag != null) InfoPill(label: tag!),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: CircleIconButton(
                    icon: isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    iconColor: isFavorite ? AppColors.danger : AppColors.text,
                    tooltip: isFavorite
                        ? 'Remove from favourites'
                        : 'Add to favourites',
                    onPressed: onFavoriteTap,
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: CircleIconButton(
                    icon: Icons.arrow_outward_rounded,
                    tooltip: 'Open $title',
                    backgroundColor: AppColors.chipSelected,
                    iconColor: AppColors.onChipSelected,
                    onPressed: onTap,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
