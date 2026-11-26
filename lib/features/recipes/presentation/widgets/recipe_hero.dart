import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../data/models/models.dart';

/// Large dish photo with small white pills floating around it: calories
/// per serving and up to two diet tags.
class RecipeHero extends StatelessWidget {
  const RecipeHero({super.key, required this.recipe, this.imageSize = 240});

  final Recipe recipe;
  final double imageSize;

  @override
  Widget build(BuildContext context) {
    final tags = recipe.dietTags.take(2).toList();
    final height = imageSize + AppSpacing.xxxl;

    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          FoodImage(
            imageUrl: recipe.imageUrl,
            size: imageSize,
            semanticLabel: recipe.title,
          ),
          // Positions follow the design: top left, right, bottom left.
          Align(
            alignment: const Alignment(-0.62, -0.62),
            child: _FloatingPill(
              label: '${recipe.caloriesPerServing} kcal / serving',
              icon: Icons.local_fire_department_outlined,
              angle: -8,
            ),
          ),
          if (tags.isNotEmpty)
            Align(
              alignment: const Alignment(0.82, 0.1),
              child: _FloatingPill(label: tags[0].label, angle: 9),
            ),
          if (tags.length > 1)
            Align(
              alignment: const Alignment(-0.7, 0.72),
              child: _FloatingPill(label: tags[1].label, angle: -4),
            ),
        ],
      ),
    );
  }
}

class _FloatingPill extends StatelessWidget {
  const _FloatingPill({required this.label, required this.angle, this.icon});

  final String label;
  final IconData? icon;

  /// Tilt in degrees.
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          color: AppColors.card,
          shape: StadiumBorder(side: BorderSide(color: AppColors.glassEdge)),
          shadows: AppTheme.softShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              if (icon != null) Icon(icon, size: 14, color: AppColors.text),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}
