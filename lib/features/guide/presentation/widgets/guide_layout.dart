import 'package:street_bridge/core/theme/app_spacing.dart';

/// Shared geometry of the player guide.
abstract final class GuideLayout {
  /// From this width a chapter puts its figure beside the text.
  static const double twoColumnWidth = 900;

  static const double maxTextWidth = 640;
  static const double maxWideWidth = 1080;

  /// Side of the chapter plug on the cable.
  static const double plugSize = 36;

  /// Distance from the content edge to the chapter text.
  static double gutter({required bool isPhone}) =>
      plugSize + (isPhone ? AppSpacing.sm : AppSpacing.lg);
}
