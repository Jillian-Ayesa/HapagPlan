import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../data/mock/mock_providers.dart';
import '../../../../data/mock/recipe_photo_credits.dart';

/// Lists who took each recipe photo and its licence.
Future<void> showPhotoCredits(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const PhotoCreditsSheet(),
  );
}

class PhotoCreditsSheet extends StatelessWidget {
  const PhotoCreditsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Semantics(
            header: true,
            child: Text('Photo credits', style: textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Recipe photos are from Wikimedia Commons, cropped to fit. '
            'Thank you to the photographers. Each photo’s page lists its '
            'full licence.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final credit in recipePhotoCredits) _CreditRow(credit: credit),
        ],
      ),
    );
  }
}

class _CreditRow extends ConsumerWidget {
  const _CreditRow({required this.credit});

  final PhotoCredit credit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final recipe = ref.watch(recipeByIdProvider(credit.recipeId));
    if (recipe == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FoodImage(imageUrl: recipe.imageUrl, size: 52),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.title, style: textTheme.titleSmall),
                Text(
                  'Photo by ${credit.author} · ${credit.license}',
                  style: textTheme.bodyMedium,
                ),
                SelectableText(
                  credit.sourceUrl,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
