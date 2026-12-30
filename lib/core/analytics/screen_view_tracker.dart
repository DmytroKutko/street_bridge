import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/core/router/app_routes.dart';

/// Logs a screen view when the visible [GoRouter] route changes.
///
/// Reads the route pattern, never the location, so a table ID cannot leak, and
/// compares it with the previous one, so rebuilds and refreshes log nothing.
final class ScreenViewTracker {
  ScreenViewTracker(this._router, this._analytics) {
    _router.routerDelegate.addListener(_onRouteChanged);
  }

  final GoRouter _router;
  final AnalyticsService _analytics;
  String? _lastScreen;

  void dispose() => _router.routerDelegate.removeListener(_onRouteChanged);

  void _onRouteChanged() {
    if (_router.routerDelegate.currentConfiguration.isEmpty) return;
    final screen = screenNameForRoute(_router.state.fullPath);
    if (screen == null || screen == _lastScreen) return;
    _lastScreen = screen;
    unawaited(_analytics.logScreenView(screen));
  }
}

/// Analytics screen name of a route pattern, or `null` for an unknown route.
String? screenNameForRoute(String? pattern) => switch (pattern) {
  AppRoutes.splash => 'splash',
  AppRoutes.menu => 'main_menu',
  AppRoutes.rules => 'game_rules',
  AppRoutes.tablePattern => 'game_table',
  AppRoutes.history => 'match_history',
  AppRoutes.account => 'account',
  AppRoutes.nickname => 'nickname',
  _ => null,
};
