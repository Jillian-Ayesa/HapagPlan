import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'press_scale.dart';

/// Round avatar showing the user's initials on a soft pastel gradient.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.size = 48, this.onTap});

  final String name;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w600, fontSize: size * 0.36);

    return Tooltip(
      message: name.trim().isEmpty ? 'Profile' : name.trim(),
      child: Semantics(
        button: onTap != null,
        child: PressScale(
          enabled: onTap != null,
          scale: PressScale.iconScale,
          child: Material(
            shape: const CircleBorder(
              side: BorderSide(color: AppColors.surface, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.aiGradientPeach,
                    AppColors.aiGradientLavender,
                  ],
                ),
              ),
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: ExcludeSemantics(
                    child: Text(initialsOf(name), style: style),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
