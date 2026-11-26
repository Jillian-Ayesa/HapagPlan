import 'package:flutter/painting.dart';

/// All HapagPlan colours. Values were sampled from `design/guide.png`
/// unless marked `// estimated`.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF009DFF);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Background gradient (top-left to bottom-right)
  static const Color gradientPeach = Color(0xFFFFE8E1);
  static const Color gradientPink = Color(0xFFFCE7F0); // estimated
  static const Color gradientLavender = Color(0xFFEBE3F8);
  static const Color gradientBlue = Color(0xFFD7E8F2);

  // Surfaces
  static const Color surface = Color(0xFFFFFFFF);

  /// Slightly transparent white used for cards over the gradient.
  static const Color card = Color(0xD9FFFFFF); // estimated (85% white)

  /// Very soft shadow tint for cards and floating elements.
  static const Color shadow = Color(0x148C7BA8); // estimated

  /// Subtle outline for dividers and unselected outlines.
  static const Color outline = Color(0xFFECE8EF); // estimated

  // Text
  static const Color text = Color(0xFF111111); // estimated (near-black)
  static const Color textMuted = Color(0xFF6E6A72); // estimated

  // Pastel tiles
  static const Color tileBlue = Color(0xFFD8EFFC);
  static const Color tileLavender = Color(0xFFEFECFF);
  static const Color tileMint = Color(0xFFDDF6EA); // estimated
  static const Color tilePink = Color(0xFFF2C2E2);
  static const Color tileGreen = Color(0xFFCDFFA8);
  static const Color tileYellow = Color(0xFFFFEFA9);

  // Floating nav bar
  static const Color navButton = Color(0xFFF3F3F5);
  static const Color aiGradientPeach = Color(0xFFFFDACF);
  static const Color aiGradientBlue = Color(0xFFCEE3F3);
  static const Color aiGradientLavender = Color(0xFFE6D5F8);

  // Chips
  static const Color chipSelected = Color(0xFF030303);
  static const Color onChipSelected = Color(0xFFFFFFFF);

  // Status
  static const Color success = Color(0xFF22B573); // estimated
  static const Color warning = Color(0xFFF5A524); // estimated
  static const Color danger = Color(0xFFEF4444); // estimated

  // Soft status backgrounds for pills and notices
  static const Color primarySoft = Color(0xFFE0F2FF); // estimated
  static const Color successSoft = Color(0xFFDDF5E9); // estimated
  static const Color warningSoft = Color(0xFFFFF1D6); // estimated
  static const Color dangerSoft = Color(0xFFFDE2E2); // estimated

  /// Thin bright edge that makes cards read as glass.
  static const Color glassEdge = Color(0x99FFFFFF); // estimated
}
