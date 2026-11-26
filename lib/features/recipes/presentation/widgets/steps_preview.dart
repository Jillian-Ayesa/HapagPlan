import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../data/models/models.dart';

/// "Steps" heading and a numbered list showing the first [previewCount]
/// steps, with a toggle to show them all.
class StepsPreview extends StatefulWidget {
  const StepsPreview({super.key, required this.steps, this.previewCount = 3});

  final List<RecipeStep> steps;
  final int previewCount;

  @override
  State<StepsPreview> createState() => _StepsPreviewState();
}

class _StepsPreviewState extends State<StepsPreview> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final steps = [...widget.steps]..sort((a, b) => a.order - b.order);
    final canExpand = steps.length > widget.previewCount;
    final shown = _expanded || !canExpand
        ? steps
        : steps.take(widget.previewCount).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Steps', style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              for (final step in shown) StepRow(step: step),
              if (canExpand)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                    ),
                    label: Text(
                      _expanded
                          ? 'Show fewer'
                          : 'Show all ${steps.length} steps',
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.text,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A numbered circle and the instruction, with a timer pill when the step
/// has one.
class StepRow extends StatelessWidget {
  const StepRow({super.key, required this.step});

  final RecipeStep step;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final timer = step.timerSeconds;

    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.tileLavender,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${step.order}',
              semanticsLabel: 'Step ${step.order}.',
              style: textTheme.titleSmall,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(step.instruction, style: textTheme.bodyMedium),
                ),
                if (timer != null && timer > 0)
                  InfoPill(
                    label: formatTimer(timer),
                    icon: Icons.timer_outlined,
                    backgroundColor: AppColors.tileBlue,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// e.g. `45 sec`, `10 min`, `1 hr 30 min`.
String formatTimer(int seconds) =>
    seconds < 60 ? '$seconds sec' : formatMinutes((seconds / 60).round());
