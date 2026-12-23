import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:street_bridge/core/analytics/analytics_mode.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Feature-agnostic analytics contract; feature events live in
/// `lib/features/<feature>/analytics/`.
///
/// Implementations never throw. Callers must not pass personal data (email,
/// nickname, user / table / match / invite IDs, cards).
abstract interface class AnalyticsService {
  Future<void> logEvent(String name, {Map<String, Object>? parameters});

  Future<void> logScreenView(String screenName);
}

/// Used where Firebase is missing (Linux, no config, failed initialization).
final class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {}

  @override
  Future<void> logScreenView(String screenName) async {}
}

/// Production [AnalyticsService] guarding against unsupported platforms or
/// browser privacy blockers so analytics never disrupt gameplay.
final class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(
    this._talker, {
    required this._mode,
    this._isWeb = kIsWeb,
    @visibleForTesting this._clientOverride,
  });

  final Talker _talker;
  final AnalyticsMode _mode;
  final bool _isWeb;
  final FirebaseAnalytics? _clientOverride;

  late final FirebaseAnalytics _client =
      _clientOverride ??
      FirebaseAnalytics.instanceFor(
        app: Firebase.app(),
        webOptions: _isWeb
            ? webAnalyticsOptions(
                Uri.base,
                isDebug: _mode == AnalyticsMode.debug,
              )
            : null,
      );

  late final Future<void> _ready = _applyCollectionSetting();

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _send(
      name,
      () => _client.logEvent(name: name, parameters: _withDebug(parameters)),
    );
  }

  @override
  Future<void> logScreenView(String screenName) {
    return _send(
      'screen_view $screenName',
      () => _client.logScreenView(
        screenName: screenName,
        parameters: _withDebug(null),
      ),
    );
  }

  Future<void> _send(String label, Future<void> Function() send) async {
    await _ready;
    if (_mode == AnalyticsMode.disabled) return;
    try {
      await send();
    } on Object catch (error) {
      _talker.debug('[Analytics] Skipped $label: $error');
    }
  }

  /// Native SDKs start with collection off (AndroidManifest / Info.plist) and
  /// remember the last value, so it is set explicitly on every launch: a dev
  /// build installed over a prod one must turn it off again.
  ///
  /// The web SDK sends nothing until it is first used, so it is left alone.
  Future<void> _applyCollectionSetting() async {
    if (_isWeb) return;
    try {
      await _client.setAnalyticsCollectionEnabled(
        _mode != AnalyticsMode.disabled,
      );
    } on Object catch (error) {
      _talker.debug('[Analytics] Collection setting failed: $error');
    }
  }

  Map<String, Object>? _withDebug(Map<String, Object>? parameters) =>
      _mode == AnalyticsMode.debug
      ? {...?parameters, 'debug_mode': 1}
      : parameters;
}

/// `gtag` configuration for the web SDK.
///
/// The app uses hash URLs (`/#/table/<tableId>`), so the automatic page view
/// is off and every event reports the bare page address without the route.
@visibleForTesting
Map<String, dynamic> webAnalyticsOptions(Uri page, {required bool isDebug}) => {
  'config': <String, dynamic>{
    'send_page_view': false,
    'page_location': '${page.origin}${page.path}',
    'allow_google_signals': false,
    'allow_ad_personalization_signals': false,
    if (isDebug) 'debug_mode': true,
  },
};
