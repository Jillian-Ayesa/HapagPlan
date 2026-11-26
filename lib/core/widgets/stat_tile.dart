import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'press_scale.dart';

/// Pastel tile with an icon in a white circle, a label and a big value.
/// Use [centered] for the recipe-detail style (Prep / Cook / Serves) and the
/// default start alignment for the home "This Week at a Glance" style.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.unit,
    this.valuePrefix,
    this.caption,
    this.labelMaxLines = 1,
    this.prefixAbove = false,
    this.valueAtBottom = false,
    this.centered = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Smaller suffix after the value, e.g. "min".
  final String? unit;

  /// Smaller text before the value, e.g. "approx." before "₱940".
  final String? valuePrefix;

  /// Small muted line under the value, e.g. "of ₱1,500–₱2,500".
  final String? caption;

  /// Lines the label may wrap to. Use 2 with labels that contain a line
  /// break to keep values aligned across a row of tiles.
  final int labelMaxLines;

  /// Puts [valuePrefix] on its own small line above the value, for narrow
  /// tiles where "approx. ₱280" would not fit on one line.
  final bool prefixAbove;

  /// Pushes the value to the bottom of the tile so values line up across a
  /// row of stretched tiles. Needs a bounded height, e.g. tiles in a [Row]
  /// with [CrossAxisAlignment.stretch] inside an [IntrinsicHeight].
  final bool valueAtBottom;
  final Color color;
  final bool centered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final alignment = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final smallValueStyle = textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w500,
    );
    final spoken =
        [
          '${label.replaceAll('\n', ' ')}:',
          ?valuePrefix,
          value,
          ?unit,
        ].join(' ') +
        (caption == null ? '' : ', $caption');

    return Semantics(
      container: true,
      button: onTap != null,
      label: spoken,
      excludeSemantics: true,
      child: PressScale(
        enabled: onTap != null,
        child: _tile(context, textTheme, alignment, smallValueStyle),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    TextTheme textTheme,
    CrossAxisAlignment alignment,
    TextStyle? smallValueStyle,
  ) {
    return Material(
      color: color,
      borderRadius: AppRadius.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: alignment,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: AppColors.text),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                label,
                maxLines: labelMaxLines,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              if (valueAtBottom) const Spacer(),
              if (prefixAbove && valuePrefix != null)
                Text(
                  valuePrefix!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.text),
                ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (valuePrefix != null && !prefixAbove)
                        TextSpan(text: '$valuePrefix ', style: smallValueStyle),
                      TextSpan(
                        text: value,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (unit != null)
                        TextSpan(text: ' $unit', style: smallValueStyle),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
              if (caption != null) ...[
                const SizedBox(height: 2),
                Text(
                  caption!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: centered ? TextAlign.center : TextAlign.start,
                  style: textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
