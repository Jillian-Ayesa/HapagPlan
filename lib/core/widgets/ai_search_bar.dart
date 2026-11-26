import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'circle_icon_button.dart';
import 'nav_icon.dart';

/// White pill search field with an AI sparkle on the left and a mic on the
/// right.
///
/// Pass [onTap] to use it as a button that opens a search screen (no text
/// entry); otherwise it is an editable field.
class AiSearchBar extends StatelessWidget {
  const AiSearchBar({
    super.key,
    this.controller,
    this.hintText = 'Search for a recipe...',
    this.onChanged,
    this.onSubmitted,
    this.onAiTap,
    this.onMicTap,
    this.onTap,
    this.onFilterTap,
    this.activeFilterCount = 0,
  });

  /// Shows a filter button before the mic when set.
  final VoidCallback? onFilterTap;

  /// Shown as a small badge on the filter button when above zero.
  final int activeFilterCount;

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onAiTap;
  final VoidCallback? onMicTap;

  /// Makes the whole bar a button. The sparkle and mic call it too.
  final VoidCallback? onTap;

  /// The white glass pill, shared with the chat's message bar.
  static final BoxDecoration decoration = BoxDecoration(
    color: AppColors.card,
    borderRadius: AppRadius.pillAll,
    border: Border.all(color: AppColors.glassEdge),
    boxShadow: AppTheme.softShadow,
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hintStyle = textTheme.bodyMedium?.copyWith(
      color: AppColors.textMuted,
    );
    final asButton = onTap != null;

    final row = Padding(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Row(
        children: [
          CircleIconButton(
            tooltip: 'Ask AI',
            size: 44,
            onPressed: asButton ? onTap : onAiTap,
            child: const NavIcon(
              NavIconType.sparkle,
              color: AppColors.text,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: asButton
                ? Text(hintText, style: hintStyle, maxLines: 1)
                : TextField(
                    controller: controller,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    textInputAction: TextInputAction.search,
                    style: textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: hintText,
                      hintStyle: hintStyle,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
          ),
          if (onFilterTap != null)
            Badge(
              isLabelVisible: activeFilterCount > 0,
              label: Text('$activeFilterCount'),
              backgroundColor: AppColors.primary,
              textColor: AppColors.onPrimary,
              offset: const Offset(-4, 4),
              child: CircleIconButton(
                icon: Icons.tune_rounded,
                tooltip: activeFilterCount > 0
                    ? 'Filters, $activeFilterCount on'
                    : 'Filters',
                size: 44,
                backgroundColor: Colors.transparent,
                onPressed: onFilterTap,
              ),
            ),
          CircleIconButton(
            icon: Icons.mic_none_rounded,
            tooltip: 'Voice search',
            size: 44,
            backgroundColor: Colors.transparent,
            onPressed: asButton ? onTap : onMicTap,
          ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: decoration,
      child: asButton
          ? Semantics(
              button: true,
              label: hintText,
              excludeSemantics: true,
              child: Material(
                type: MaterialType.transparency,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: onTap, child: row),
              ),
            )
          : row,
    );
  }
}
