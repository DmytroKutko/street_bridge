import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Feature-agnostic analytics contract delegating to Firebase Analytics.
abstract interface class AnalyticsService {
  Future<void> logEvent(String name, {Map<String, Object>? parameters});
}

/// Production [AnalyticsService] guarding against unsupported platforms or
/// browser privacy blockers so analytics never disrupt gameplay.
final class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(this._talker, {required this._isEnabled});

  final Talker _talker;
  final bool _isEnabled;

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    if (!_isEnabled) {
      return;
    }
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } on Object catch (error) {
      _talker.debug('[Analytics] Skipped $name: $error');
    }
  }
}
