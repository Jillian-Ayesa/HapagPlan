import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/ai_search_bar.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/meal_plan_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../../grocery/application/grocery_list_provider.dart';

/// Home tab: greeting, AI search, the week at a glance and today's meals.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(userProfileProvider).name;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: PageListView(
        children: [
          _TopBar(name: name),
          const SizedBox(height: AppSpacing.xxl),
          _Greeting(name: name),
          const SizedBox(height: AppSpacing.xl),
          AiSearchBar(
            hintText: 'Search for a recipe...',
            onTap: () => context.go(AppRoutes.assistant),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _WeekGlanceCard(),
          const SizedBox(height: AppSpacing.xxl),
          const _TodaysPlanSection(),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleIconButton(
          icon: Icons.menu_rounded,
          tooltip: 'Menu',
          onPressed: () => context.push(AppRoutes.settings),
        ),
        const Spacer(),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          onPressed: () => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(content: Text('No new notifications')),
            ),
        ),
        const SizedBox(width: AppSpacing.md),
        UserAvatar(name: name, onTap: () => context.push(AppRoutes.settings)),
      ],
    );
  }
}

/// "Hello, Ana 👋" and the big title. The first word sits in a white
/// rounded box, like the "AI" badge in the design.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.displaySmall?.copyWith(height: 1.15);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello, $name 👋',
          style: textTheme.bodyLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          header: true,
          label: 'Ano ang ulam?',
          excludeSemantics: true,
          child: Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text('Ano', style: titleStyle),
                  ),
                ),
                const TextSpan(text: ' ang ulam?'),
              ],
            ),
            style: titleStyle,
          ),
        ),
      ],
    );
  }
}

class _WeekGlanceCard extends ConsumerWidget {
  const _WeekGlanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final plan = ref.watch(mealPlanProvider);
    final estCost = ref.watch(mealPlanEstCostProvider);
    final toBuy = ref
        .watch(groceryListProvider)
        .where((item) => !item.alreadyHave)
        .length;
    final range = '${formatPeso(plan.budgetMin)}–${formatPeso(plan.budgetMax)}';

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.md,
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                const Icon(
                  Icons.assignment_outlined,
                  size: 22,
                  color: AppColors.text,
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'This Week at a Glance',
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: StatTile(
                    icon: Icons.calendar_month_rounded,
                    label: 'Meals\nplanned',
                    labelMaxLines: 2,
                    value: '${plan.meals.length}',
                    caption: 'this week',
                    color: AppColors.tileBlue,
                    onTap: () => context.go(AppRoutes.planner),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 4,
                  child: StatTile(
                    icon: Icons.shopping_basket_outlined,
                    label: 'Grocery\nitems',
                    labelMaxLines: 2,
                    value: '$toBuy',
                    caption: 'to buy',
                    color: AppColors.tileLavender,
                    onTap: () => context.go(AppRoutes.grocery),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 5,
                  child: StatTile(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Weekly\nbudget',
                    labelMaxLines: 2,
                    valuePrefix: 'approx.',
                    value: formatPeso(roundApprox(estCost)),
                    caption: 'of $range',
                    color: AppColors.tileMint,
                    onTap: () => context.push(AppRoutes.budget),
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

/// Today's meals as horizontal cards. If nothing is planned today, shows the
/// next cooking day instead, and an empty state when the week has no meals.
class _TodaysPlanSection extends ConsumerWidget {
  const _TodaysPlanSection();

  static const _glows = [
    AppColors.tileLavender,
    AppColors.gradientPeach,
    AppColors.tileBlue,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(mealPlanProvider);
    final today = DayOfWeek.fromWeekday(DateTime.now().weekday);
    final upcoming = _nextPlannedDay(plan, today);

    if (upcoming == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: "Today's Plan"),
          const SizedBox(height: AppSpacing.lg),
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: EmptyState(
              icon: Icons.restaurant_menu_rounded,
              title: 'No meals planned yet',
              message:
                  'Pick your cooking days and budget, and we will '
                  'suggest Filipino meals for the week.',
              actionLabel: 'Plan my week',
              onAction: () => context.go(AppRoutes.planner),
            ),
          ),
        ],
      );
    }

    final (day, meals) = upcoming;
    final title = day == today ? "Today's Plan" : 'Up next · ${day.label}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          onAction: () => context.go(AppRoutes.planner),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              for (final (index, meal) in meals.indexed)
                if (ref.watch(recipeByIdProvider(meal.recipeId))
                    case final recipe?)
                  SizedBox(
                    width: 160,
                    child: MealPlanCard(
                      mealTypeLabel: meal.mealType.label,
                      title: recipe.title,
                      imageUrl: recipe.imageUrl,
                      detail: formatMinutes(recipe.totalMinutes),
                      glowColor: _glows[index % _glows.length],
                      onTap: () => context.push(AppRoutes.recipe(recipe.id)),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  /// The first day from [today] to Sunday with meals, else the earliest day
  /// in the week with meals. Meals are sorted breakfast → dinner.
  static (DayOfWeek, List<PlannedMeal>)? _nextPlannedDay(
    MealPlan plan,
    DayOfWeek today,
  ) {
    final days = [
      ...DayOfWeek.values.skip(today.index),
      ...DayOfWeek.values.take(today.index),
    ];
    for (final day in days) {
      final meals = plan.mealsOn(day)
        ..sort((a, b) => a.mealType.index.compareTo(b.mealType.index));
      if (meals.isNotEmpty) return (day, meals);
    }
    return null;
  }
}
