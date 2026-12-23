import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/core/localization/app_language.dart';

/// Events for preferences changed by the player.
@lazySingleton
final class SettingsAnalytics {
  SettingsAnalytics(this._analytics);

  final AnalyticsService _analytics;

  void languageChanged(AppLanguage language) => unawaited(
    _analytics.logEvent(
      'language_changed',
      parameters: {'app_language': language.name},
    ),
  );
}
