import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

abstract final class AppTheme {
  /// Very soft shadow for cards and floating elements. Material elevation
  /// shadows are too hard for this design, so use this with a BoxDecoration.
  static const List<BoxShadow> softShadow = [
    BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 8)),
  ];

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(seedColor: AppColors.primary)
        .copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          surface: AppColors.surface,
          onSurface: AppColors.text,
          onSurfaceVariant: AppColors.textMuted,
          outline: AppColors.outline,
          outlineVariant: AppColors.outline,
          shadow: AppColors.shadow,
          error: AppColors.danger,
          surfaceTint: Colors.transparent,
        );

    final textTheme = _textTheme();

    return ThemeData(
      colorScheme: colorScheme,
      textTheme: textTheme,
      // Screens paint their own pastel gradient via GradientBackground.
      scaffoldBackgroundColor: Colors.transparent,
      dividerColor: AppColors.outline,
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        // Dark status bar icons over the light pastel background.
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.outline,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          shape: const StadiumBorder(),
          textStyle: textTheme.titleMedium,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.card,
        shadowColor: AppColors.shadow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.chipSelected
              : AppColors.surface,
        ),
        labelStyle: textTheme.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.onChipSelected
                : AppColors.text,
          ),
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        prefixIconColor: AppColors.text,
        suffixIconColor: AppColors.text,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide(color: AppColors.danger, width: 1.5),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.danger),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.primarySoft,
        thumbColor: AppColors.primary,
        overlayColor: AppColors.primary.withValues(alpha: 0.12),
        valueIndicatorColor: AppColors.chipSelected,
        valueIndicatorTextStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.onChipSelected,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.surface,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.onPrimary),
        side: const BorderSide(color: AppColors.textMuted, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primarySoft,
        circularTrackColor: AppColors.primarySoft,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.text,
          fixedSize: const Size.square(48),
          shape: const CircleBorder(),
        ),
      ),
    );
  }

  /// Builds the Urbanist text theme. Each style goes through
  /// `GoogleFonts.urbanist` individually because google_fonts 9 returns a
  /// `material_ui` TextTheme from `urbanistTextTheme`, which is not the
  /// TextTheme type ThemeData expects in this Flutter SDK.
  static TextTheme _textTheme() {
    TextStyle urbanist(
      double size,
      FontWeight weight, {
      Color color = AppColors.text,
      double height = 1.4,
      double letterSpacing = 0,
    }) {
      return GoogleFonts.urbanist(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    TextStyle display(double size) =>
        urbanist(size, FontWeight.w300, height: 1.1, letterSpacing: -0.5);
    TextStyle heading(double size) =>
        urbanist(size, FontWeight.w500, height: 1.2);

    return TextTheme(
      displayLarge: display(56),
      displayMedium: display(44),
      displaySmall: display(34),
      headlineLarge: heading(30),
      headlineMedium: heading(26),
      headlineSmall: heading(22),
      titleLarge: heading(20),
      titleMedium: heading(16),
      titleSmall: heading(14),
      bodyLarge: urbanist(16, FontWeight.w400),
      bodyMedium: urbanist(14, FontWeight.w400),
      bodySmall: urbanist(12, FontWeight.w400, color: AppColors.textMuted),
      labelLarge: urbanist(14, FontWeight.w600, height: 1.2),
      labelMedium: urbanist(12, FontWeight.w500, height: 1.2),
      labelSmall: urbanist(
        11,
        FontWeight.w500,
        color: AppColors.textMuted,
        height: 1.2,
      ),
    );
  }
}
