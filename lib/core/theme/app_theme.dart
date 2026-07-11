import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final colorScheme = ColorScheme.light(
      primary: AppColors.terracotta,
      onPrimary: AppColors.cream,
      secondary: AppColors.dustyBlue,
      onSecondary: AppColors.cream,
      tertiary: AppColors.mutedGold,
      onTertiary: AppColors.charcoalBrown,
      error: AppColors.brickRed,
      onError: AppColors.cream,
      surface: AppColors.cream,
      onSurface: AppColors.charcoalBrown,
      surfaceContainer: AppColors.dustyRose.withValues(alpha: 0.25),
      surfaceContainerHigh: AppColors.dustyRose.withValues(alpha: 0.35),
    );
    return _themeFrom(colorScheme);
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.dark(
      primary: AppColors.terracottaLight,
      onPrimary: AppColors.charcoalBrown,
      secondary: AppColors.dustyBlueLight,
      onSecondary: AppColors.charcoalBrown,
      tertiary: AppColors.mutedGoldLight,
      onTertiary: AppColors.charcoalBrown,
      error: AppColors.brickRedLight,
      onError: AppColors.charcoalBrown,
      surface: AppColors.charcoalBrown,
      onSurface: AppColors.cream,
      surfaceContainer: AppColors.charcoalBrownLight,
      surfaceContainerHigh: AppColors.dustyRoseDark,
    );
    return _themeFrom(colorScheme);
  }

  static ThemeData _themeFrom(ColorScheme colorScheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.primary.withValues(alpha: 0.25),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(48, 48),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
  }
}

/// Display font applied explicitly to headers/branding only — never set as
/// the theme-wide default so data-dense screens stay on the legible sans.
class AppTypography {
  AppTypography._();

  static const displayFontFamily = 'AppDisplay';

  static TextStyle displayHeader(BuildContext context) {
    return Theme.of(context).textTheme.headlineMedium!.copyWith(
      fontFamily: displayFontFamily,
    );
  }
}
