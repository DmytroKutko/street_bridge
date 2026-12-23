import 'package:street_bridge/core/config/app_flavor.dart';

/// Decides which builds report to Firebase Analytics.
///
/// `dev` and `prod` share one Firebase project (and one Android application
/// ID), so the only thing keeping development traffic out of the production
/// reports is not sending it.
enum AnalyticsMode {
  /// Nothing is collected (default for dev, debug and profile builds).
  disabled,

  /// Regular collection: release builds of the `prod` flavor.
  enabled,

  /// Opt-in collection marked with `debug_mode`, visible in DebugView.
  debug;

  static const bool _debugRequested = bool.fromEnvironment('ANALYTICS_DEBUG');

  static AnalyticsMode resolve({
    required AppFlavor flavor,
    required bool isReleaseBuild,
    bool debugRequested = _debugRequested,
  }) {
    if (debugRequested) return AnalyticsMode.debug;
    return flavor.isProd && isReleaseBuild
        ? AnalyticsMode.enabled
        : AnalyticsMode.disabled;
  }
}
