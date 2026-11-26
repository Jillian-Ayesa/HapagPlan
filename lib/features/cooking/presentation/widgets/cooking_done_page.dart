import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../data/models/models.dart';

/// Last cooking page: the finished dish pops in with a few sparkles, then
/// "Mmm! Masarap!". The animation plays when [active] first turns true.
class CookingDonePage extends StatefulWidget {
  const CookingDonePage({super.key, required this.recipe, this.active = true});

  final Recipe recipe;

  /// Whether this page is the one on screen.
  final bool active;

  static const title = 'Mmm! Masarap!';

  @override
  State<CookingDonePage> createState() => _CookingDonePageState();
}

class _CookingDonePageState extends State<CookingDonePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  Animation<double> _phase(double begin, double end, [Curve? curve]) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: curve ?? Curves.easeOutCubic),
      );

  late final _dish = _phase(0, 0.55, Curves.easeOutBack);
  late final _sparkles = _phase(0.35, 0.8, Curves.easeOutBack);
  late final _title = _phase(0.4, 0.8);
  late final _message = _phase(0.55, 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybePlay();
  }

  @override
  void didUpdateWidget(CookingDonePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybePlay();
  }

  void _maybePlay() {
    if (!widget.active || _controller.value > 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 300,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ScaleTransition(
                    scale: Tween(begin: 0.6, end: 1.0).animate(_dish),
                    child: FadeTransition(
                      opacity: _phase(0, 0.3),
                      child: RotationTransition(
                        turns: Tween(begin: -0.04, end: 0.0).animate(_dish),
                        child: FoodImage(
                          imageUrl: widget.recipe.imageUrl,
                          size: 240,
                          semanticLabel: widget.recipe.title,
                        ),
                      ),
                    ),
                  ),
                  ..._sparkleSpots.map(
                    (spot) => Align(
                      alignment: spot.alignment,
                      child: ScaleTransition(
                        scale: _sparkles,
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: spot.size,
                          color: spot.color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Rise(
              animation: _title,
              child: Semantics(
                header: true,
                child: Text(
                  CookingDonePage.title,
                  textAlign: TextAlign.center,
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Rise(
              animation: _message,
              child: Text(
                'Your ${widget.recipe.title} is ready. Kain na!',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Sparkle = ({Alignment alignment, double size, Color color});

const List<_Sparkle> _sparkleSpots = [
  (alignment: Alignment(-0.95, -0.75), size: 28, color: AppColors.warning),
  (alignment: Alignment(0.95, -0.45), size: 22, color: AppColors.primary),
  (alignment: Alignment(-0.85, 0.8), size: 18, color: AppColors.tilePink),
];

/// Fades [child] in while it rises into place.
class _Rise extends StatelessWidget {
  const _Rise({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}
