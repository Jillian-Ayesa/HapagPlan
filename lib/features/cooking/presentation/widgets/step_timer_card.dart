import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../application/countdown_controller.dart';

/// Countdown ring with start / pause and reset for a timed step.
class StepTimerCard extends StatelessWidget {
  const StepTimerCard({super.key, required this.controller});

  final CountdownController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final (status, statusColor) = c.isDone
            ? ('Time’s up!', AppColors.success)
            : c.isRunning
            ? ('Running', AppColors.primary)
            : c.hasStarted
            ? ('Paused', AppColors.textMuted)
            : ('Timer', AppColors.textMuted);

        return GlassCard(
          glowColor: c.isDone ? AppColors.successSoft : AppColors.tileBlue,
          child: Row(
            children: [
              _Ring(controller: c),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        status,
                        style: textTheme.titleMedium?.copyWith(
                          color: statusColor,
                        ),
                      ),
                    ),
                    Text(
                      'of ${formatCountdown(c.duration)}',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryPillButton(
                            label: c.isRunning
                                ? 'Pause'
                                : c.hasStarted && !c.isDone
                                ? 'Resume'
                                : 'Start',
                            icon: c.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            onPressed: c.isDone
                                ? null
                                : c.isRunning
                                ? c.pause
                                : c.start,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        CircleIconButton(
                          icon: Icons.replay_rounded,
                          tooltip: 'Reset timer',
                          backgroundColor: AppColors.navButton,
                          iconColor: c.hasStarted
                              ? AppColors.text
                              : AppColors.outline,
                          onPressed: c.hasStarted ? c.reset : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.controller});

  final CountdownController controller;

  @override
  Widget build(BuildContext context) {
    final remaining = controller.remaining;

    return Semantics(
      label: '${spokenCountdown(remaining)} left',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 108,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: 1 - controller.progress,
              strokeWidth: 8,
              strokeCap: StrokeCap.round,
              color: controller.isDone ? AppColors.success : null,
            ),
            Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    formatCountdown(remaining),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
