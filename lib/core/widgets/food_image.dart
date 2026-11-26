import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// A dish photo from an asset path or URL, shown as a round plate with a
/// white rim and a soft shadow. Shows a plate icon when the image is
/// missing or fails to load.
class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.imageUrl,
    this.size = 120,
    this.semanticLabel,
  });

  final String imageUrl;
  final double size;
  final String? semanticLabel;

  /// Share of [size] the plate takes, leaving room for the shadow.
  static const _plateScale = 0.88;

  @override
  Widget build(BuildContext context) {
    final plate = size * _plateScale;
    final fallback = Center(
      child: Icon(
        Icons.rice_bowl_outlined,
        size: size * 0.34,
        color: AppColors.textMuted,
      ),
    );
    final image = imageUrl.startsWith('http')
        ? Image.network(
            imageUrl,
            fit: BoxFit.cover,
            semanticLabel: semanticLabel,
            errorBuilder: (_, _, _) => fallback,
          )
        : Image.asset(
            imageUrl,
            fit: BoxFit.cover,
            semanticLabel: semanticLabel,
            errorBuilder: (_, _, _) => fallback,
          );

    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Container(
          width: plate,
          height: plate,
          padding: EdgeInsets.all(size >= 100 ? 4 : 2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surface, AppColors.navButton],
            ),
            boxShadow: AppTheme.softShadow,
          ),
          child: ClipOval(child: SizedBox.expand(child: image)),
        ),
      ),
    );
  }
}
