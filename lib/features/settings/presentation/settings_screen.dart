import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_reset.dart';
import '../../../app/routes.dart';
import '../../../core/constants/app_info.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/portion_stepper.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../core/widgets/secondary_pill_button.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../../auth/application/auth_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../recipes/application/recipe_browser_provider.dart';
import 'widgets/diet_allergy_sheet.dart';
import 'widgets/photo_credits_sheet.dart';
import 'widgets/settings_dialogs.dart';
import 'widgets/settings_tiles.dart';

/// Profile, diet and allergies, favourites, about and disclaimers, and
/// "Reset app data". Opened from the Home menu and avatar.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);

    void save(UserProfile updated) =>
        ref.read(savedProfileProvider.notifier).save(updated);

    return PageListView(
      children: [
        ScreenHeader(
          title: 'Settings',
          onBack: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
        if (ref.watch(authRepositoryProvider).canSignIn) ...[
          const SizedBox(height: AppSpacing.xxl),
          const _AccountSection(),
        ],
        const SizedBox(height: AppSpacing.xxl),
        SettingsSection(
          title: 'Profile',
          children: [
            SettingsRow(
              icon: Icons.person_outline_rounded,
              title: 'Name',
              value: profile.name.isEmpty ? 'Not set' : profile.name,
              trailing: const Icon(
                Icons.edit_outlined,
                size: 20,
                color: AppColors.textMuted,
              ),
              onTap: () async {
                final name = await showEditNameDialog(context, profile.name);
                if (name != null) save(profile.copyWith(name: name));
              },
            ),
            SettingsRow(
              icon: Icons.groups_outlined,
              title: 'Household size',
              value: 'Portions for new plans',
              trailing: PortionStepper(
                value: profile.householdSize,
                min: OnboardingState.minHouseholdSize,
                max: OnboardingState.maxHouseholdSize,
                label: 'Household size',
                onChanged: (size) =>
                    save(profile.copyWith(householdSize: size)),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        SettingsSection(
          title: 'Diet and allergies',
          children: [
            SettingsRow(
              icon: Icons.eco_outlined,
              iconColor: AppColors.tileMint,
              title: 'Diet preferences',
              value: _summary([
                for (final t in DietTag.values)
                  if (profile.dietTags.contains(t)) t.label,
              ]),
              onTap: () => _editDiet(context, ref, profile),
            ),
            SettingsRow(
              icon: Icons.no_food_outlined,
              iconColor: AppColors.dangerSoft,
              title: 'Allergies',
              value: _summary([
                for (final a in Allergen.values)
                  if (profile.allergens.contains(a)) a.label,
              ]),
              onTap: () => _editDiet(context, ref, profile),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        const _FavouritesSection(),
        const SizedBox(height: AppSpacing.xxl),
        SettingsSection(
          title: 'About and disclaimers',
          children: [
            SettingsInfoRow(
              icon: Icons.restaurant_menu_rounded,
              iconColor: AppColors.tileBlue,
              title: 'HapagPlan $appVersion',
              body:
                  'A Filipino meal planner. This early version uses sample '
                  'recipes and prices.',
            ),
            SettingsInfoRow(
              icon: Icons.health_and_safety_outlined,
              iconColor: AppColors.warningSoft,
              title: 'Allergy safety',
              body:
                  'Allergen info comes from recipe data and may be '
                  'incomplete. Always check product packaging, and ask '
                  'before serving guests with allergies.',
            ),
            SettingsInfoRow(
              icon: Icons.auto_awesome_outlined,
              title: 'AI suggestions',
              body:
                  'AI suggestions come from Google Gemini and may be wrong. '
                  'Check every suggestion '
                  'against your allergies and diet before cooking.',
            ),
            SettingsInfoRow(
              icon: Icons.payments_outlined,
              iconColor: AppColors.tileYellow,
              title: 'Costs',
              body: 'Costs are estimates and may differ from actual prices.',
            ),
            SettingsRow(
              icon: Icons.photo_library_outlined,
              iconColor: AppColors.tileMint,
              title: 'Photo credits',
              value: 'Recipe photos from Wikimedia Commons',
              onTap: () => showPhotoCredits(context),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        _ResetButton(onPressed: () => _reset(context, ref)),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Clears everything you’ve entered and starts setup again.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  static String _summary(List<String> labels) =>
      labels.isEmpty ? 'None' : labels.join(', ');

  Future<void> _editDiet(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    final choice = await DietAllergySheet.show(
      context,
      dietTags: profile.dietTags.toSet(),
      allergens: profile.allergens.toSet(),
    );
    if (choice == null) return;
    // Keep the enum order so summaries read the same every time.
    ref
        .read(savedProfileProvider.notifier)
        .save(
          ref
              .read(userProfileProvider)
              .copyWith(
                dietTags: [
                  for (final t in DietTag.values)
                    if (choice.dietTags.contains(t)) t,
                ],
                allergens: [
                  for (final a in Allergen.values)
                    if (choice.allergens.contains(a)) a,
                ],
              ),
        );
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    if (!await confirmResetAppData(context) || !context.mounted) return;
    resetAppData(ref.invalidate);
    context.go(AppRoutes.onboardingProfile);
  }
}

/// The Google account and "Sign out".
class _AccountSection extends ConsumerWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider);

    return SettingsSection(
      title: 'Account',
      children: [
        SettingsRow(
          icon: Icons.account_circle_outlined,
          title: (user?.name.isNotEmpty ?? false)
              ? user!.name
              : 'Google account',
          value: user?.email,
        ),
        SettingsRow(
          icon: Icons.logout_rounded,
          iconColor: AppColors.tileLavender,
          title: 'Sign out',
          onTap: () async {
            if (!await confirmSignOut(context)) return;
            await ref.read(authUserProvider.notifier).signOut();
          },
        ),
      ],
    );
  }
}

/// Hearted recipes the user can still eat. Recipes with one of their
/// allergens are left out, with a note saying how many.
class _FavouritesSection extends ConsumerWidget {
  const _FavouritesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favoriteRecipesProvider);
    final safe = ref.watch(safeRecipesProvider);
    final portions = ref.watch(userProfileProvider).householdSize;
    final favourites = [
      for (final r in safe)
        if (ids.contains(r.id)) r,
    ];
    final hidden = ids.length - favourites.length;
    final textTheme = Theme.of(context).textTheme;

    return SettingsSection(
      title: 'Favourites',
      children: [
        if (favourites.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No favourites yet. Tap the heart on a recipe to keep it '
                  'here.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryPillButton(
                  label: 'Browse recipes',
                  icon: Icons.menu_book_outlined,
                  onPressed: () => context.go(AppRoutes.recipes),
                ),
              ],
            ),
          ),
        for (final recipe in favourites)
          _FavouriteRow(
            recipe: recipe,
            portions: portions,
            onTap: () => context.push(AppRoutes.recipe(recipe.id)),
            onRemove: () =>
                ref.read(favoriteRecipesProvider.notifier).toggle(recipe.id),
          ),
        if (hidden > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              hidden == 1
                  ? '1 favourite is hidden because it has one of your '
                        'allergens.'
                  : '$hidden favourites are hidden because they have your '
                        'allergens.',
              style: textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _FavouriteRow extends StatelessWidget {
  const _FavouriteRow({
    required this.recipe,
    required this.portions,
    required this.onTap,
    required this.onRemove,
  });

  final Recipe recipe;
  final int portions;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: AppRadius.mdAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      FoodImage(imageUrl: recipe.imageUrl, size: 48),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recipe.title,
                              style: textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatMinutes(recipe.totalMinutes)} · '
                              '${formatApproxPeso(recipe.estCostFor(portions))} '
                              'for $portions',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        PressScale(
          scale: PressScale.iconScale,
          child: IconButton(
            tooltip: 'Remove ${recipe.title} from favourites',
            onPressed: onRemove,
            icon: const Icon(Icons.favorite_rounded, color: AppColors.danger),
          ),
        ),
      ],
    );
  }
}

class _ResetButton extends StatelessWidget {
  const _ResetButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Reset app data',
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: AppColors.dangerSoft,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                const Icon(Icons.restart_alt_rounded, color: AppColors.danger),
                // Text in ink, not red: red on the soft red is too faint.
                Text(
                  'Reset app data',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
