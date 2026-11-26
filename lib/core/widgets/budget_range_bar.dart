import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/formatters.dart';
import 'info_pill.dart';

enum BudgetStatus {
  below(
    'Below your range',
    Icons.south_rounded,
    AppColors.primary,
    AppColors.primarySoft,
  ),
  within(
    'Within your range',
    Icons.check_circle_rounded,
    AppColors.success,
    AppColors.successSoft,
  ),
  above(
    'Above your range',
    Icons.north_rounded,
    AppColors.danger,
    AppColors.dangerSoft,
  );

  const BudgetStatus(this.label, this.icon, this.color, this.softColor);

  final String label;
  final IconData icon;
  final Color color;
  final Color softColor;

  static BudgetStatus of(double total, double min, double max) {
    if (total < min) return below;
    if (total > max) return above;
    return within;
  }

  /// Status line for [total] against the [min]–[max] range: "Within your
  /// range", "Below your range" or "About ₱X above your range".
  static String describe(double total, double min, double max) {
    final status = of(total, min, max);
    if (status != above) return status.label;
    // Never "About ₱0 above" for a total just past the max.
    final over = math.max(5, roundApprox(total - max));
    return 'About ${formatPeso(over)} above your range';
  }
}

/// Shows the estimated weekly total against the user's budget range.
/// The green band is the range; the dot is the estimate, coloured blue
/// (below), green (within) or red (above). Use [large] for the budget
/// screen: a bigger total, a status line instead of a pill and a thicker
/// bar.
class BudgetRangeBar extends StatelessWidget {
  const BudgetRangeBar({
    super.key,
    required this.estimatedTotal,
    required this.budgetMin,
    required this.budgetMax,
    this.large = false,
  }) : assert(budgetMin <= budgetMax);

  final double estimatedTotal;
  final double budgetMin;
  final double budgetMax;
  final bool large;

  BudgetStatus get status =>
      BudgetStatus.of(estimatedTotal, budgetMin, budgetMax);

  String get _statusText =>
      BudgetStatus.describe(estimatedTotal, budgetMin, budgetMax);

  String get _gapText => switch (status) {
    BudgetStatus.below =>
      '${formatApproxPeso(budgetMin - estimatedTotal)} under your minimum',
    BudgetStatus.within =>
      '${formatApproxPeso(budgetMax - estimatedTotal)} left before your max',
    BudgetStatus.above =>
      '${formatApproxPeso(estimatedTotal - budgetMax)} over your max',
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = this.status;
    final range = '${formatPeso(budgetMin)} – ${formatPeso(budgetMax)}';
    // The large status line already says how far above the range it is.
    final showGap = !large || status != BudgetStatus.above;

    return Semantics(
      container: true,
      label:
          'Estimated total ${formatApproxPeso(estimatedTotal)}. '
          '$_statusText, ${large ? 'your range' : 'budget'} $range.'
          '${showGap ? ' $_gapText.' : ''}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (large)
            _LargeHeader(
              total: estimatedTotal,
              status: status,
              statusText: _statusText,
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimated total',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        formatApproxPeso(estimatedTotal),
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                InfoPill(
                  label: status.label,
                  backgroundColor: status.softColor,
                  foregroundColor: status.color,
                ),
              ],
            ),
          SizedBox(height: large ? AppSpacing.xl : AppSpacing.lg),
          _Bar(
            total: estimatedTotal,
            min: budgetMin,
            max: budgetMax,
            color: status.color,
            large: large,
          ),
          SizedBox(height: large ? AppSpacing.md : AppSpacing.sm),
          if (large)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'Your range $range'),
                  if (showGap)
                    TextSpan(
                      text: '\n$_gapText',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
                height: 1.5,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Budget $range',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                if (showGap)
                  Flexible(
                    child: Text(
                      _gapText,
                      textAlign: TextAlign.end,
                      style: textTheme.bodySmall?.copyWith(
                        color: status.color,
                        fontWeight: FontWeight.w600,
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

/// "Estimated total", the big approx. value and the coloured status line.
class _LargeHeader extends StatelessWidget {
  const _LargeHeader({
    required this.total,
    required this.status,
    required this.statusText,
  });

  final double total;
  final BudgetStatus status;
  final String statusText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estimated total this week',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'approx. ',
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              TextSpan(text: formatPeso(roundApprox(total))),
            ],
          ),
          style: textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.md),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: status.softColor,
            shape: const StadiumBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.sm,
              children: [
                Icon(status.icon, size: 18, color: status.color),
                Flexible(
                  child: Text(
                    statusText,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.text,
                    ),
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

class _Bar extends StatelessWidget {
  const _Bar({
    required this.total,
    required this.min,
    required this.max,
    required this.color,
    required this.large,
  });

  final double total;
  final double min;
  final double max;
  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final height = large ? 32.0 : 20.0;
    final track = large ? 16.0 : 10.0;
    final dot = large ? 28.0 : 18.0;
    final fill = large ? 6.0 : 4.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Leave headroom past the max so "above your range" is visible.
        final scale = math.max(1.0, math.max(max, total) * 1.15);
        double x(double value) =>
            (value / scale * width).clamp(0, width).toDouble();

        final trackTop = (height - track) / 2;
        final dotLeft = (x(total) - dot / 2).clamp(0, width - dot).toDouble();

        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: trackTop,
                height: track,
                child: const DecoratedBox(
                  decoration: ShapeDecoration(
                    color: AppColors.navButton,
                    shape: StadiumBorder(),
                  ),
                ),
              ),
              Positioned(
                left: x(min),
                width: x(max) - x(min),
                top: trackTop,
                height: track,
                child: const DecoratedBox(
                  decoration: ShapeDecoration(
                    color: AppColors.successSoft,
                    shape: StadiumBorder(),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                width: x(total),
                top: (height - fill) / 2,
                height: fill,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: color,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              Positioned(
                left: dotLeft,
                top: (height - dot) / 2,
                child: Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.surface,
                      width: large ? 4 : 3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
