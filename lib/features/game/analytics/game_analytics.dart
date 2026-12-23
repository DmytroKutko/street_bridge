import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';

/// Why a match stopped before it was finished (`matches.aborted_reason`).
enum MatchAbortReason {
  userDecision('user_decision'),
  playerLeft('player_left'),
  hostLeft('host_left'),
  hostClosed('host_closed'),
  hostDisconnected('host_disconnected'),
  disconnectTimeout('disconnect_timeout'),
  other('other');

  MatchAbortReason(this.wireName);

  final String wireName;

  /// Unknown server values become [other], so free text is never sent.
  static MatchAbortReason fromWire(String? value) => values.firstWhere(
    (reason) => reason.wireName == value,
    orElse: () => other,
  );
}

/// Match lifecycle events, logged by every human player for themselves.
///
/// The same transition can arrive as an HTTP reply, a Realtime event and a
/// resync snapshot, in different BLoCs. The match ID is kept in memory to
/// report it once, and is never sent.
@lazySingleton
final class GameAnalytics {
  GameAnalytics(this._analytics);

  final AnalyticsService _analytics;
  String? _lastStartedMatchId;
  String? _lastEndedMatchId;

  void matchStarted({
    required String matchId,
    required int playerCount,
    required int botCount,
  }) {
    if (matchId == _lastStartedMatchId) return;
    _lastStartedMatchId = matchId;
    unawaited(
      _analytics.logEvent(
        'match_started',
        parameters: {'player_count': playerCount, 'bot_count': botCount},
      ),
    );
  }

  void matchFinished({
    required String matchId,
    required int playerCount,
    required int botCount,
    required int? roundCount,
    required bool isLoser,
  }) {
    if (!_claimEnd(matchId)) return;
    unawaited(
      _analytics.logEvent(
        'match_finished',
        parameters: {
          'player_count': playerCount,
          'bot_count': botCount,
          'round_count': ?roundCount,
          'result': isLoser ? 'lost' : 'won',
        },
      ),
    );
  }

  void matchAborted({
    required String matchId,
    required MatchAbortReason reason,
  }) {
    if (!_claimEnd(matchId)) return;
    unawaited(
      _analytics.logEvent(
        'match_aborted',
        parameters: {'reason': reason.wireName},
      ),
    );
  }

  bool _claimEnd(String matchId) {
    if (matchId == _lastEndedMatchId) return false;
    _lastEndedMatchId = matchId;
    return true;
  }
}
