import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../data/models/models.dart';

/// "AI pick" or "Your pick" pill for a planned meal.
class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source});

  final MealSource source;

  @override
  Widget build(BuildContext context) {
    final isAi = source == MealSource.ai;
    return InfoPill(
      label: source.label,
      icon: isAi ? Icons.auto_awesome_rounded : Icons.person_outline_rounded,
      backgroundColor: isAi
          ? AppColors.aiGradientLavender
          : AppColors.navButton,
    );
  }
}
