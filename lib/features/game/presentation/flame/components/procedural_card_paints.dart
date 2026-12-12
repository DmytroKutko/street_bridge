import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';

/// Pre-allocated static [Paint]s shared across all `ProceduralCardComponent`s
/// to guarantee zero per-frame allocations inside `render(Canvas)`.
abstract final class ProceduralCardPaints {
  static final Paint face = Paint()..color = AppColors.cardFace;

  static final Paint shadow = Paint()
    ..color = const Color(0x73060B16)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

  static final Paint playableGlow = Paint()
    ..color = const Color(0x7038BDF8)
    ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8);

  static final Paint selectedGlow = Paint()
    ..color = const Color(0xB87CE8FF)
    ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 11);

  static final Paint defaultBorder = Paint()
    ..color = AppColors.cardBorderDefault
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  static final Paint playableBorder = Paint()
    ..color = AppColors.accentNeonCyan
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;

  static final Paint selectedBorder = Paint()
    ..color = AppColors.accentNeonTube
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.8;

  static final Paint dimScrim = Paint()..color = AppColors.cardUnplayableScrim;

  static final Paint badgeFill = Paint()..color = AppColors.accentNeonCyan;

  static final Paint badgeBorder = Paint()
    ..color = AppColors.bgRoomDeep
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
}
