import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/services/keep_screen_on.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../../../core/widgets/secondary_pill_button.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../application/countdown_controller.dart';
import 'widgets/cooking_done_page.dart';
import 'widgets/cooking_step_page.dart';
import 'widgets/ingredient_checklist_page.dart';

/// Full-screen cooking flow: an ingredient checklist, one step per page
/// (swipe or Back / Next) with timers, then "Mmm! Masarap!".
/// Keeps the screen on while open.
class CookingModeScreen extends ConsumerStatefulWidget {
  const CookingModeScreen({super.key, required this.recipeId, this.portions});

  final String recipeId;

  /// Portions to scale the ingredients to. Defaults to the household size.
  final int? portions;

  static const minPortions = 1;
  static const maxPortions = 10;

  @override
  ConsumerState<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends ConsumerState<CookingModeScreen> {
  final _pages = PageController();
  final _checked = <int>{};

  /// Timers by step index, kept here so they keep running on other pages.
  final _timers = <int, CountdownController>{};
  late final KeepScreenOn _screen;
  late final Recipe? _recipe;
  late final List<RecipeStep> _steps;
  late final int _portions;
  int _page = 0;
  bool _anyRunning = false;

  int get _lastStepPage => _steps.length;
  int get _donePage => _steps.length + 1;

  @override
  void initState() {
    super.initState();
    _screen = ref.read(keepScreenOnProvider)..enable();

    _recipe = ref.read(recipeByIdProvider(widget.recipeId));
    _steps = [...?_recipe?.steps]..sort((a, b) => a.order - b.order);
    _portions = (widget.portions ?? ref.read(userProfileProvider).householdSize)
        .clamp(CookingModeScreen.minPortions, CookingModeScreen.maxPortions);

    for (var i = 0; i < _steps.length; i++) {
      final seconds = _steps[i].timerSeconds;
      if (seconds == null || seconds <= 0) continue;
      final timer = CountdownController(Duration(seconds: seconds));
      var wasDone = false;
      timer.addListener(() {
        if (timer.isDone && !wasDone) _onTimerDone(i);
        wasDone = timer.isDone;
        _syncRunning();
      });
      _timers[i] = timer;
    }
  }

  @override
  void dispose() {
    _screen.disable();
    for (final timer in _timers.values) {
      timer.dispose();
    }
    _pages.dispose();
    super.dispose();
  }

  void _syncRunning() {
    final running = _timers.values.any((t) => t.isRunning);
    if (running != _anyRunning && mounted) {
      setState(() => _anyRunning = running);
    }
  }

  void _onTimerDone(int stepIndex) {
    if (!mounted) return;
    HapticFeedback.vibrate();
    final stepPage = stepIndex + 1;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          showCloseIcon: true,
          content: Text('Step ${_steps[stepIndex].order} timer is done'),
          action: _page == stepPage
              ? null
              : SnackBarAction(
                  label: 'Go to step',
                  onPressed: () => _goTo(stepPage),
                ),
        ),
      );
  }

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Asks first when a timer is running, since leaving stops it.
  Future<void> _close() async {
    if (_anyRunning) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Stop cooking?'),
          content: const Text('Your running timers will stop.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep cooking'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Stop'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    for (final timer in _timers.values) {
      timer.pause();
    }
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    final allergens = ref.watch(userProfileProvider.select((p) => p.allergens));

    if (recipe == null) {
      return _Message(
        icon: Icons.search_off_rounded,
        title: 'Recipe not found',
        message: 'This recipe may have been removed.',
        onClose: _close,
      );
    }
    // Allergens are a hard exclusion: never walk through an unsafe recipe.
    final matches = recipe.allergens.where(allergens.contains).toList();
    if (matches.isNotEmpty) {
      return _Message(
        icon: Icons.warning_amber_rounded,
        title: 'Not safe for you',
        message:
            '${recipe.title} contains '
            '${matches.map((a) => a.label).join(', ')}, which is on your '
            'allergen list.',
        onClose: _close,
      );
    }

    return PopScope(
      canPop: !_anyRunning,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: GradientBackground(
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopBar(
                  title: _titleFor(_page),
                  progress: _page >= 1 && _page <= _lastStepPage
                      ? _page / _steps.length
                      : null,
                  onClose: _close,
                ),
                if (_timers.isNotEmpty)
                  _RunningTimers(
                    timers: {
                      for (final MapEntry(:key, :value) in _timers.entries)
                        // Hide the timer of the step on screen.
                        if (key + 1 != _page) _steps[key].order: value,
                    },
                    onOpen: (order) =>
                        _goTo(_steps.indexWhere((s) => s.order == order) + 1),
                  ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [
                      IngredientChecklistPage(
                        recipe: recipe,
                        portions: _portions,
                        checked: _checked,
                        onToggle: (i) => setState(
                          () => _checked.contains(i)
                              ? _checked.remove(i)
                              : _checked.add(i),
                        ),
                      ),
                      for (var i = 0; i < _steps.length; i++)
                        CookingStepPage(step: _steps[i], timer: _timers[i]),
                      CookingDonePage(
                        recipe: recipe,
                        active: _page == _donePage,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _BottomBar(children: _buttonsFor(_page)),
        ),
      ),
    );
  }

  String _titleFor(int page) {
    if (page == 0) return 'Get ready';
    if (page <= _lastStepPage) return 'Step $page of ${_steps.length}';
    return '';
  }

  List<Widget> _buttonsFor(int page) {
    if (page == 0) {
      return [
        PrimaryPillButton(
          label: 'Start',
          icon: Icons.play_arrow_rounded,
          onPressed: () => _goTo(_steps.isEmpty ? _donePage : 1),
        ),
      ];
    }
    if (page == _donePage) {
      return [
        PrimaryPillButton(
          label: 'Back to Home',
          icon: Icons.home_rounded,
          onPressed: () => context.go(AppRoutes.home),
        ),
      ];
    }
    return [
      SecondaryPillButton(
        label: 'Back',
        icon: Icons.arrow_back_rounded,
        onPressed: () => _goTo(page - 1),
      ),
      PrimaryPillButton(
        label: page == _lastStepPage ? 'Finish' : 'Next',
        icon: page == _lastStepPage
            ? Icons.check_rounded
            : Icons.arrow_forward_rounded,
        onPressed: () => _goTo(page + 1),
      ),
    ];
  }
}

/// Pills for timers that are running (or just finished) on other steps,
/// e.g. "Step 1 · 14:32". Tap one to go to its step.
class _RunningTimers extends StatelessWidget {
  const _RunningTimers({required this.timers, required this.onOpen});

  /// Timers by step number.
  final Map<int, CountdownController> timers;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(timers.values.toList()),
      builder: (context, _) {
        final active = [
          for (final MapEntry(key: order, value: timer) in timers.entries)
            if (timer.isRunning || timer.isDone) (order, timer),
        ];
        if (active.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xs,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (order, timer) in active)
                ActionChip(
                  avatar: Icon(
                    timer.isDone
                        ? Icons.alarm_on_rounded
                        : Icons.timer_outlined,
                    size: 18,
                    color: timer.isDone ? AppColors.success : AppColors.text,
                  ),
                  label: Text(
                    timer.isDone
                        ? 'Step $order · done'
                        : 'Step $order · ${formatCountdown(timer.remaining)}',
                  ),
                  tooltip: 'Go to step $order',
                  onPressed: () => onOpen(order),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.progress,
    required this.onClose,
  });

  final String title;

  /// Step progress from 0 to 1, or null to hide the bar.
  final double? progress;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Close cooking mode',
                onPressed: onClose,
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              // Balances the close button so the title stays centred.
              const SizedBox(width: 48),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: AppSpacing.md),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: AppRadius.pillAll,
                child: LinearProgressIndicator(value: progress, minHeight: 6),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Sticky buttons at the bottom, side by side.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.sm,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              Expanded(child: children[i]),
            ],
          ],
        ),
      ),
    );
  }
}

/// Not found or not safe: a message and a way out.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
    required this.onClose,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyState(
                icon: icon,
                title: title,
                message: message,
                actionLabel: 'Go back',
                onAction: onClose,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
