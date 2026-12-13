import 'dart:async';
import 'dart:math' as math;

import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Waits for [duration]; injectable so tests never sleep.
typedef RealtimeDelay = Future<void> Function(Duration duration);

/// Guarantees a private Realtime channel is only joined with a real token.
///
/// Without a token `realtime_client` falls back to the anon apikey, RLS on
/// `realtime.messages` answers `Unauthorized`, and the client then rejoins
/// every few seconds forever. The gate instead retries the token fetch with
/// backoff, pushes the token to the socket (`setAuth`) and only then lets the
/// caller subscribe. It also keeps a per-channel budget of token refreshes
/// after an `Unauthorized` reply so a denied channel is retried a bounded
/// number of times instead of endlessly.
final class RealtimeAuthGate {
  /// [_applyToken] pushes a token to the socket (`realtime.setAuth`).
  RealtimeAuthGate(
    this._tokenProvider,
    this._applyToken,
    this._talker, {
    this.backoff = const [
      Duration(milliseconds: 500),
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 15),
      Duration(seconds: 30),
    ],
    this.maxUnauthorizedRetries = 3,
    RealtimeDelay? delay,
  }) : assert(backoff.isNotEmpty, 'backoff needs at least one step'),
       _delay = delay ?? Future<void>.delayed;

  final RealtimeTokenProvider _tokenProvider;
  final Future<void> Function(String token) _applyToken;
  final Talker _talker;
  final RealtimeDelay _delay;

  /// Waits between token fetch attempts; the last step repeats.
  final List<Duration> backoff;

  /// Token refreshes allowed per channel scope after `Unauthorized`.
  final int maxUnauthorizedRetries;

  /// Bumped by [cancel] so pending [authorize] calls give up.
  int _generation = 0;
  final Map<String, int> _unauthorizedRetries = <String, int>{};

  /// Fetches a token (retrying with backoff until one arrives) and applies it
  /// to the socket. With [forceRefresh] the cached token is dropped first,
  /// e.g. after the server rejected it.
  ///
  /// Returns `false` when [cancel] was called meanwhile; the caller must then
  /// not subscribe.
  Future<bool> authorize({bool forceRefresh = false}) async {
    final generation = _generation;
    if (forceRefresh) _tokenProvider.invalidate();
    for (var attempt = 0; ; attempt++) {
      final token = await _tokenProvider.getToken();
      if (generation != _generation) return false;
      if (token != null) {
        await _applyToken(token);
        return generation == _generation;
      }
      final wait = backoff[math.min(attempt, backoff.length - 1)];
      _talker.warning(
        '[Realtime] no realtime token (attempt ${attempt + 1}); '
        'private channels wait, retry in ${wait.inMilliseconds} ms',
      );
      await _delay(wait);
      if (generation != _generation) return false;
    }
  }

  /// Takes one token refresh from [scope]'s `Unauthorized` budget.
  ///
  /// Returns the attempt number (1-based), or `null` when the budget is spent.
  int? takeUnauthorizedRetry(String scope) {
    final used = _unauthorizedRetries[scope] ?? 0;
    if (used >= maxUnauthorizedRetries) return null;
    _unauthorizedRetries[scope] = used + 1;
    return used + 1;
  }

  /// Restores [scope]'s budget, e.g. once its channel subscribed again.
  void resetUnauthorizedRetries(String scope) =>
      _unauthorizedRetries.remove(scope);

  /// Abandons pending [authorize] calls and clears every retry budget.
  void cancel() {
    _generation++;
    _unauthorizedRetries.clear();
  }
}
