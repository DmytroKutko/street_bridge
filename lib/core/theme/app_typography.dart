import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:street_bridge/core/theme/app_colors.dart';

/// Typography scale built on `Science Gothic`, `Roboto`, and `JetBrains Mono`.
abstract final class AppTypography {
  static TextStyle _scienceGothic({
    required double fontSize,
    required FontWeight fontWeight,
    Color color = AppColors.textPrimary,
    double letterSpacing = 0.6,
    double? height,
  }) {
    return GoogleFonts.scienceGothic(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle gameDisplay({Color color = AppColors.textLight}) =>
      _scienceGothic(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 1.4,
      );

  static TextStyle modalTitle({Color color = AppColors.textLight}) =>
      _scienceGothic(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 1.2,
      );

  static TextStyle gameButton({
    double fontSize = 22,
    Color color = AppColors.textPrimary,
  }) => _scienceGothic(
    fontSize: fontSize,
    fontWeight: FontWeight.w600,
    color: color,
    letterSpacing: 1,
  );

  static TextStyle gameButtonSm({Color color = AppColors.textPrimary}) =>
      gameButton(fontSize: 16, color: color);

  static TextStyle gameHud({
    double fontSize = 16,
    Color color = AppColors.textPrimary,
  }) => _scienceGothic(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: color,
    letterSpacing: 0.5,
  );

  static TextStyle gameStatus({
    double fontSize = 14,
    Color color = AppColors.textSecondary,
  }) => _scienceGothic(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: color,
    letterSpacing: 0.4,
  );

  static TextStyle body({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.textSecondary,
  }) => GoogleFonts.roboto(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: 1.35,
  );

  static TextStyle mono({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.textLight,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
  );

  static TextStyle cardRank({required double fontSize, required Color color}) =>
      GoogleFonts.roboto(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1,
      );
}
