import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/budget_range_bar.dart';
import '../../application/budget_provider.dart';

/// Bars of each week's estimated total over a soft green band for the
/// budget range. Bars take the status colour (below, within, above). The
/// selected bar shows its approx. total; this week starts selected and a
/// tap anywhere in a week's column selects it.
class BudgetHistoryChart extends StatefulWidget {
  const BudgetHistoryChart({
    super.key,
    required this.weeks,
    required this.budgetMin,
    required this.budgetMax,
    this.height = 200,
  });

  final List<WeekEstimate> weeks;
  final double budgetMin;
  final double budgetMax;
  final double height;

  static String weekLabel(WeekEstimate week) =>
      week.isCurrent ? 'This week' : formatShortDate(week.weekStart);

  /// e.g. "₱0", "₱500", "₱1k", "₱2.5k".
  static String axisLabel(double value) {
    if (value < 1000) return formatPeso(value);
    final k = value / 1000;
    final text = k == k.roundToDouble() ? '${k.toInt()}' : k.toStringAsFixed(1);
    return '₱${text}k';
  }

  @override
  State<BudgetHistoryChart> createState() => _BudgetHistoryChartState();
}

class _BudgetHistoryChartState extends State<BudgetHistoryChart> {
  late int _selected = widget.weeks.length - 1;

  List<WeekEstimate> get weeks => widget.weeks;
  double get budgetMin => widget.budgetMin;
  double get budgetMax => widget.budgetMax;

  static String weekLabel(WeekEstimate week) =>
      BudgetHistoryChart.weekLabel(week);

  @override
  void didUpdateWidget(BudgetHistoryChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selected >= weeks.length) _selected = weeks.length - 1;
  }

  void _onTouch(FlTouchEvent event, BarTouchResponse? response) {
    if (event is! FlTapUpEvent) return;
    final index = response?.spot?.touchedBarGroupIndex;
    if (index != null && index != _selected) {
      setState(() => _selected = index);
    }
  }

  String get _spoken {
    final parts = [
      for (final week in weeks)
        '${weekLabel(week)}, ${formatApproxPeso(week.total)}, '
            '${BudgetStatus.of(week.total, budgetMin, budgetMax).label.toLowerCase()}',
    ];
    return 'Estimated totals for the last ${weeks.length} weeks. '
        '${parts.join('. ')}.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final axisStyle = textTheme.labelSmall?.copyWith(
      color: AppColors.textMuted,
    );
    final peak = weeks.fold(budgetMax, (m, w) => math.max(m, w.total));
    // Headroom for the tooltip above the tallest bar.
    final maxY = math.max(500.0, (peak * 1.2 / 500).ceil() * 500.0);
    final interval = maxY <= 4000 ? 1000.0 : 2000.0;

    return Semantics(
      container: true,
      label: _spoken,
      excludeSemantics: true,
      child: SizedBox(
        height: widget.height,
        child: BarChart(
          BarChartData(
            minY: 0,
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: interval,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: AppColors.outline, strokeWidth: 1),
            ),
            rangeAnnotations: RangeAnnotations(
              horizontalRangeAnnotations: [
                HorizontalRangeAnnotation(
                  y1: budgetMin,
                  y2: budgetMax,
                  color: AppColors.successSoft,
                ),
              ],
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: interval,
                  getTitlesWidget: (value, meta) {
                    // Skip the extra label fl_chart adds at maxY.
                    if (value % interval != 0) return const SizedBox.shrink();
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        BudgetHistoryChart.axisLabel(value),
                        style: axisStyle,
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= weeks.length) {
                      return const SizedBox.shrink();
                    }
                    final week = weeks[i];
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        weekLabel(week),
                        style: week.isCurrent
                            ? axisStyle?.copyWith(
                                color: AppColors.text,
                                fontWeight: FontWeight.w700,
                              )
                            : axisStyle,
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              // Built-in tooltips only show while a finger is down; the
              // selected bar keeps its tooltip instead.
              handleBuiltInTouches: false,
              allowTouchBarBackDraw: true,
              touchCallback: _onTouch,
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => AppColors.chipSelected,
                tooltipBorderRadius: AppRadius.mdAll,
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                    BarTooltipItem(
                      formatApproxPeso(rod.toY),
                      (textTheme.labelMedium ?? const TextStyle()).copyWith(
                        color: AppColors.onChipSelected,
                      ),
                    ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < weeks.length; i++)
                BarChartGroupData(
                  x: i,
                  showingTooltipIndicators: [if (i == _selected) 0],
                  barRods: [
                    BarChartRodData(
                      toY: weeks[i].total,
                      width: 28,
                      color: BudgetStatus.of(
                        weeks[i].total,
                        budgetMin,
                        budgetMax,
                      ).color,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      // Invisible full-height column, so short bars are
                      // easy to tap.
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: Colors.transparent,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
