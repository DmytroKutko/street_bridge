import 'dart:async';

import 'package:meta/meta.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Signature of a periodic timer factory, injectable for deterministic tests.
typedef PeriodicTimerFactory = Timer Function(
  Duration period,
  void Function(Timer timer) callback,
);

/// Keeps the Realtime socket JWT in step with Firebase ID token refreshes.
///
/// Private channels are authorized by `realtime.messages` RLS against the JWT
/// the socket carries. `realtime_client` only re-reads a custom access token on
/// (re)connect, so an hour-long session would otherwise keep sending an expired
/// Firebase token and get kicked from its private channels. Firebase refreshes
/// the ID token once it is within 5 minutes of expiry, so polling every
/// [interval] (< 5 minutes) always picks the fresh token up in time.
final class RealtimeAuthRefresher {
  RealtimeAuthRefresher(
    this._refreshAuth,
    this._talker, {
    this.interval = const Duration(minutes: 4),
    @visibleForTesting PeriodicTimerFactory? timerFactory,
  }) : _timerFactory = timerFactory ?? Timer.periodic;

  final Future<void> Function() _refreshAuth;
  final Talker _talker;
  final PeriodicTimerFactory _timerFactory;

  /// How often the current ID token is pushed to the Realtime socket.
  final Duration interval;

  Timer? _timer;

  /// Whether periodic refreshing is currently active.
  bool get isRunning => _timer?.isActive ?? false;

  /// Starts periodic refreshing (idempotent).
  void start() {
    if (isRunning) return;
    _timer = _timerFactory(interval, (_) => unawaited(refreshNow()));
  }

  /// Stops periodic refreshing.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Pushes the latest ID token to the socket now (e.g. right before a join).
  ///
  /// Never throws: a failed refresh only means the next tick or the socket's
  /// own reconnect retries with a newer token.
  Future<void> refreshNow() async {
    try {
      await _refreshAuth();
    } on Object catch (error) {
      _talker.warning('[Realtime] auth refresh failed: $error');
    }
  }
}
