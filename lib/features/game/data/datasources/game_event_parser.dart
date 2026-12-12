import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/game/data/dtos/game_dtos.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Parses raw `table:<tableId>` and `hand:<matchId>:<secret>` Broadcast messages
/// into typed [GameRealtimeEvent]s, returning `null` for unrelated events.
GameRealtimeEvent? parseGameRealtimeMessage({
  required String tableId,
  required String matchId,
  required RealtimeEventMessage message,
}) {
  final payload = message.payload;
  try {
    return switch (message.event) {
      'turn_resolved' => _parseTurnResolved(tableId, matchId, payload),
      'player_state_synced' => _parsePlayerStateSynced(matchId, payload),
      'match_paused' => _parseMatchPaused(tableId, matchId, payload),
      'match_resumed' => _parseMatchResumed(tableId, matchId, payload),
      'match_ended' => _parseMatchEnded(tableId, matchId, payload),
      'match_aborted' => _parseMatchAborted(tableId, matchId, payload),
      'table_closed' => _parseTableClosed(tableId, payload),
      'match_started' => _parseMatchStarted(tableId, payload),
      kTableChannelRejoinedEvent => const TableChannelRejoinedRealtimeEvent(),
      kTableChannelAccessDeniedEvent =>
        const TableChannelAccessDeniedRealtimeEvent(),
      _ => null,
    };
  } on Object {
    return null;
  }
}

bool _matchesScope({
  required String tableId,
  required String matchId,
  required Map<String, dynamic> payload,
}) {
  final payloadTableId = payload['table_id'] as String?;
  if (payloadTableId != null && payloadTableId != tableId) {
    return false;
  }
  final payloadMatchId = payload['match_id'] as String?;
  if (payloadMatchId != null && payloadMatchId != matchId) {
    return false;
  }
  return true;
}

GameRealtimeEvent? _parseTurnResolved(
  String tableId,
  String matchId,
  Map<String, dynamic> payload,
) {
  if (!_matchesScope(tableId: tableId, matchId: matchId, payload: payload)) {
    return null;
  }
  return TurnResolvedRealtimeEvent(
    stateVersion: (payload['state_version'] as num).toInt(),
    actorSeatIndex: (payload['actor_seat_index'] as num).toInt(),
    events: parseTurnEventList(payload['events']),
  );
}

GameRealtimeEvent? _parsePlayerStateSynced(
  String matchId,
  Map<String, dynamic> payload,
) {
  final payloadMatchId = payload['match_id'] as String?;
  if (payloadMatchId != null && payloadMatchId != matchId) {
    return null;
  }
  final playerViewRaw = payload['player_view'];
  if (playerViewRaw is! Map<String, dynamic>) {
    return null;
  }
  final playerView = parseMultiplayerPlayerView(playerViewRaw);
  if (playerView.matchId != matchId) {
    return null;
  }
  return PlayerStateSyncedRealtimeEvent(
    stateVersion:
        (payload['state_version'] as num?)?.toInt() ?? playerView.stateVersion,
    playerView: playerView,
  );
}

GameRealtimeEvent? _parseMatchPaused(
  String tableId,
  String matchId,
  Map<String, dynamic> payload,
) {
  if (!_matchesScope(tableId: tableId, matchId: matchId, payload: payload)) {
    return null;
  }
  final pauseRaw = payload['pause_state'];
  if (pauseRaw is! Map<String, dynamic>) {
    return null;
  }
  return MatchPausedRealtimeEvent(
    stateVersion: (payload['state_version'] as num).toInt(),
    pauseState: parseMatchPauseState(pauseRaw),
  );
}

GameRealtimeEvent? _parseMatchResumed(
  String tableId,
  String matchId,
  Map<String, dynamic> payload,
) {
  if (!_matchesScope(tableId: tableId, matchId: matchId, payload: payload)) {
    return null;
  }
  return MatchResumedRealtimeEvent(
    stateVersion: (payload['state_version'] as num).toInt(),
    resumedUserId: payload['resumed_user_id'] as String? ?? '',
  );
}

GameRealtimeEvent? _parseMatchEnded(
  String tableId,
  String matchId,
  Map<String, dynamic> payload,
) {
  if (!_matchesScope(tableId: tableId, matchId: matchId, payload: payload)) {
    return null;
  }
  return MatchEndedRealtimeEvent(
    stateVersion: (payload['state_version'] as num).toInt(),
    matchNumber: (payload['match_number'] as num).toInt(),
    reason: MatchEndReason.fromWire(payload['reason'] as String),
    winnerSeatIndex: (payload['winner_seat_index'] as num?)?.toInt(),
    loserSeatIndices: parseIntList(payload['loser_seat_indices']),
    finalMatchScores: parseIntKeyMap(payload['final_match_scores']),
    updatedTableLosses: parseIntKeyMap(payload['updated_table_losses']),
  );
}

GameRealtimeEvent? _parseMatchAborted(
  String tableId,
  String matchId,
  Map<String, dynamic> payload,
) {
  if (!_matchesScope(tableId: tableId, matchId: matchId, payload: payload)) {
    return null;
  }
  return MatchAbortedRealtimeEvent(
    reason: payload['reason'] as String? ?? 'guest_disconnected',
    removedUserIds: parseStringList(payload['removed_user_ids']),
  );
}

GameRealtimeEvent? _parseTableClosed(
  String tableId,
  Map<String, dynamic> payload,
) {
  final payloadTableId = payload['table_id'] as String?;
  if (payloadTableId != null && payloadTableId != tableId) {
    return null;
  }
  return TableClosedRealtimeEvent(
    reason: payload['reason'] as String? ?? 'host_closed',
  );
}

GameRealtimeEvent? _parseMatchStarted(
  String tableId,
  Map<String, dynamic> payload,
) {
  final payloadTableId = payload['table_id'] as String?;
  if (payloadTableId != null && payloadTableId != tableId) {
    return null;
  }
  final nextMatchId = payload['match_id'] as String?;
  if (nextMatchId == null || nextMatchId.isEmpty) {
    return null;
  }
  return MatchStartedRealtimeEvent(
    matchId: nextMatchId,
    matchNumber: (payload['match_number'] as num?)?.toInt() ?? 1,
    stateVersion: (payload['state_version'] as num?)?.toInt() ?? 1,
  );
}
