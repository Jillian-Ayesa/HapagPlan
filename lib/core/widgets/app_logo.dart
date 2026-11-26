import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// HapagPlan logo: a steaming bowl on a calendar, as a rounded tile. The
/// same artwork as the launcher icon and the Android launch screens.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 88});

  static const asset = 'assets/images/app_logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.22);
    return Semantics(
      label: 'HapagPlan logo',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppTheme.softShadow,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
