import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_typography.dart';

/// Persisted theme preference for standalone non-Flame auxiliary screens.
///
/// Core Flame scenes (Main Menu and Game Table) always render in the dark
/// Midnight Club & Neon Cyan visual identity.
enum AppThemeMode {
  system,
  dark,
  light;

  ThemeMode toFlutterThemeMode() => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.dark => ThemeMode.dark,
    AppThemeMode.light => ThemeMode.light,
  };
}

/// Application [ThemeData] builders for Midnight Club dark & auxiliary themes.
abstract final class AppTheme {
  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.accentNeonCyan,
      onPrimary: AppColors.bgRoomDeep,
      secondary: AppColors.accentNeonTube,
      onSecondary: AppColors.bgRoomDeep,
      surface: AppColors.bgPanelDark,
      onSurface: AppColors.textLight,
      error: AppColors.statusError,
      onError: AppColors.textLight,
      outline: AppColors.borderHud,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bgRoomDeep,
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.bgPanelDark,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHud,
        contentTextStyle: AppTypography.body(color: AppColors.textLight),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceHud,
        hintStyle: AppTypography.body(color: AppColors.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: const OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.borderHud, width: 2),
          borderRadius: BorderRadius.zero,
        ),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.borderHud, width: 2),
          borderRadius: BorderRadius.zero,
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.accentNeonCyan, width: 2),
          borderRadius: BorderRadius.zero,
        ),
      ),
    );
  }
}
