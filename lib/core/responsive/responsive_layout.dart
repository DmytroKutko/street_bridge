import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Canonical responsive breakpoints defined in `design/DESIGN.md`.
enum ScreenFormFactor {
  /// `< 600 px` width — Portrait Locked on mobile.
  phone,

  /// `600 .. 1024 px` width (portrait tablet).
  tabletPortrait,

  /// `1024 .. 1280 px` width (landscape tablet).
  tabletLandscape,

  /// `> 1280 px` (wide Web / Linux desktop).
  desktop;

  bool get isPhone => this == ScreenFormFactor.phone;
  bool get isWide =>
      this == ScreenFormFactor.tabletLandscape ||
      this == ScreenFormFactor.desktop;
}

/// Evaluates the active [ScreenFormFactor] for a viewport width.
ScreenFormFactor formFactorForWidth(double width) {
  if (width < 600) {
    return ScreenFormFactor.phone;
  }
  if (width < 1024) {
    return ScreenFormFactor.tabletPortrait;
  }
  if (width < 1280) {
    return ScreenFormFactor.tabletLandscape;
  }
  return ScreenFormFactor.desktop;
}

/// Enforces `portraitUp` lock on phones (`shortestSide < 600 px`) on mobile
/// targets while allowing free orientation on tablets and desktop/Web.
Future<void> enforceResponsiveOrientationPolicy() async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }

  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view == null) {
    return;
  }
  final logicalSize = view.physicalSize / view.devicePixelRatio;
  if (logicalSize.shortestSide < 600) {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
  } else {
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }
}
