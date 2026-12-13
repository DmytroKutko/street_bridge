import 'package:flutter/material.dart';

/// Midnight Club & Neon Cyan color palette from `design/DESIGN.md`.
///
/// Feature widgets MUST consume colors through [AppColors] or [Theme.of]
/// instead of raw hex literals.
abstract final class AppColors {
  // Core surfaces & overlays
  static const Color bgRoomDeep = Color(0xFF060B16);
  static const Color bgIcon = Color(0xFF0C1421);
  static const Color bgPanelDark = Color(0xFF0E1D31);
  static const Color surfaceHud = Color(0xFF12283C);
  static const Color surfaceButton = Color(0xFF12283F);
  static const Color surfaceButtonHover = Color(0xFF183858);
  static const Color surfaceAvatarBg = Color(0xFF1B3A54);
  static const Color surfaceModalRow = Color(0xFF102338);

  /// Dark-blue fill a hinted `PixelButton`
  /// breathes towards when it is the suggested next action.
  static const Color surfaceButtonHint = Color(0xFF1E40AF);
  static const Color overlayScrim = Color(0xB8060B16); // rgba(6, 11, 22, 0.72)

  // Borders & neon accents
  static const Color borderButton = Color(0xFF2F6184);
  static const Color borderHud = Color(0xFF3B6B8F);
  static const Color accentNeonCyan = Color(0xFF38BDF8);
  static const Color accentNeonTube = Color(0xFF7CE8FF);
  static const Color accentTextCyan = Color(0xFF8AD8F5);

  // Text & semantic statuses
  static const Color textPrimary = Color(0xFF8AD8F5);
  static const Color textSecondary = Color(0xFFA8B8CE);
  static const Color textLight = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF64748B);
  static const Color statusOnline = Color(0xFF22C55E);
  static const Color statusWarning = Color(0xFFF59E0B);
  static const Color statusError = Color(0xFFF43F5E);

  // Procedural playing card surfaces & suits
  static const Color cardFace = Color(0xFFF8F6F0);
  static const Color cardBorderDefault = Color(0xFF1E293B);
  static const Color cardSuitBlack = Color(0xFF0F172A);
  static const Color cardSuitRed = Color(0xFFDC2626);
  static const Color cardUnplayableScrim = Color(0x73060B16); // 45% opacity
}
