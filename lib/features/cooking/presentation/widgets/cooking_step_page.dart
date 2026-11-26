import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../data/models/models.dart';
import '../../application/countdown_controller.dart';
import 'step_timer_card.dart';

/// One step in large, readable text, with its timer when it has one.
class CookingStepPage extends StatelessWidget {
  const CookingStepPage({super.key, required this.step, this.timer});

  final RecipeStep step;
  final CountdownController? timer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final timer = this.timer;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.tileLavender,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${step.order}',
                  semanticsLabel: 'Step ${step.order}',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                step.instruction,
                style: textTheme.headlineSmall?.copyWith(
                  fontSize: 24,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (timer != null) ...[
          const SizedBox(height: AppSpacing.lg),
          StepTimerCard(controller: timer),
        ],
      ],
    );
  }
}
