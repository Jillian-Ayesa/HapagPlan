import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/nav_icon.dart';

/// Small round avatar for the assistant: the sparkle on the AI gradient
/// used by the centre tab.
class AiAvatar extends StatelessWidget {
  const AiAvatar({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.aiGradientPeach,
              AppColors.aiGradientLavender,
              AppColors.aiGradientBlue,
            ],
          ),
        ),
        alignment: Alignment.center,
        child: NavIcon(
          NavIconType.sparkle,
          color: AppColors.text,
          size: size * 0.5,
        ),
      ),
    );
  }
}
