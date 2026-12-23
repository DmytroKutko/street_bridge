import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';

/// Guest session, registration and sign-in events.
@lazySingleton
final class AuthAnalytics {
  AuthAnalytics(this._analytics);

  final AnalyticsService _analytics;
  String? _lastGuestUserId;

  /// Logged once per guest and app run: every return to the splash bootstraps
  /// the session again. [userId] only detects repeats and is never sent.
  void guestSessionStarted({required String userId}) {
    if (userId == _lastGuestUserId) return;
    _lastGuestUserId = userId;
    unawaited(_analytics.logEvent('guest_session_started'));
  }

  /// A registered profile now exists (the nickname was accepted).
  void signedUp(AccountSignInMethod method) => unawaited(
    _analytics.logEvent('sign_up', parameters: {'method': method.name}),
  );

  /// The player entered an account that was already registered.
  void loggedIn(AccountSignInMethod method) => unawaited(
    _analytics.logEvent('login', parameters: {'method': method.name}),
  );
}
