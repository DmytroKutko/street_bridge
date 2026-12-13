import 'package:street_bridge/features/game/data/dtos/game_turn_event_parser.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

export 'game_turn_event_parser.dart';

/// Parses wire `match_status` into [MultiplayerMatchStatus].
MultiplayerMatchStatus parseMultiplayerMatchStatus(String raw) => switch (raw) {
  'in_progress' => MultiplayerMatchStatus.inProgress,
  'paused' => MultiplayerMatchStatus.paused,
  'finished' => MultiplayerMatchStatus.finished,
  'aborted' => MultiplayerMatchStatus.aborted,
  _ => throw FormatException('Unknown MultiplayerMatchStatus: "$raw".'),
};

/// Parses wire `pause_state` matching `serializeMatchPauseState`.
MatchPauseState parseMatchPauseState(Map<String, dynamic> json) {
  return MatchPauseState(
    disconnectedUserIds: parseStringList(json['disconnected_user_ids']),
    disconnectedDisplayNames: parseStringList(
      json['disconnected_display_names'],
    ),
    pausedAt: DateTime.parse(json['paused_at'] as String).toUtc(),
    pauseExpiresAt: DateTime.parse(json['pause_expires_at'] as String).toUtc(),
    graceWindowSeconds: (json['grace_window_seconds'] as num?)?.toInt() ?? 15,
    timeoutSeconds: (json['timeout_seconds'] as num?)?.toInt() ?? 120,
  );
}

/// Parses a single seat entry from `SanitizedPlayerView.players`.
SanitizedSeatSummary parseSanitizedSeatSummary(Map<String, dynamic> json) {
  return SanitizedSeatSummary(
    seatIndex: (json['seat_index'] as num).toInt(),
    userId: json['user_id'] as String,
    displayName: json['display_name'] as String,
    cardCount: (json['card_count'] as num).toInt(),
    isBot: json['is_bot'] as bool? ?? false,
  );
}

/// Parses wire `round_continue` (round-end confirmation gate).
RoundContinueState parseRoundContinueState(Map<String, dynamic> json) {
  final deadlineRaw = json['deadline_at'];
  return RoundContinueState(
    nextRoundLeadSeat: (json['next_round_lead_seat'] as num).toInt(),
    confirmedSeatIndices: parseIntList(json['confirmed_seat_indices']),
    deadlineAt: deadlineRaw is String
        ? DateTime.parse(deadlineRaw).toUtc()
        : null,
  );
}

/// Parses wire `view` matching `serializeSanitizedPlayerView`.
SanitizedPlayerView parseSanitizedPlayerView(Map<String, dynamic> json) {
  final playersRaw = json['players'] as List<dynamic>? ?? const <dynamic>[];
  final players = List<SanitizedSeatSummary>.unmodifiable([
    for (final item in playersRaw)
      if (item is Map<String, dynamic>) parseSanitizedSeatSummary(item),
  ]);

  final topDiscardRaw = json['top_discard_card'];
  final topDiscardCard = topDiscardRaw is Map<String, dynamic>
      ? parsePlayingCard(topDiscardRaw)
      : null;

  final matchStatusRaw = json['match_status'];
  final activeSuitRaw = json['active_suit'];
  final topRankRaw = json['top_rank'];
  final roundEndRaw = json['round_end'];
  final roundContinueRaw = json['round_continue'];

  return SanitizedPlayerView(
    tableId: json['table_id'] as String,
    hostUserId: json['host_user_id'] as String,
    status: TableSessionStatus.fromWire(json['status'] as String),
    viewerSeatIndex: (json['viewer_seat_index'] as num).toInt(),
    matchNumber: (json['match_number'] as num?)?.toInt(),
    matchStatus: matchStatusRaw is String
        ? MatchStatus.fromWire(matchStatusRaw)
        : null,
    roundNumber: (json['round_number'] as num?)?.toInt(),
    hand: parsePlayingCardList(json['hand']),
    players: players,
    drawDeckCount: (json['draw_deck_count'] as num?)?.toInt() ?? 0,
    topDiscardCard: topDiscardCard,
    activeSuit: activeSuitRaw is String
        ? CardSuit.fromWire(activeSuitRaw)
        : null,
    topRank: topRankRaw is String ? CardRank.fromWire(topRankRaw) : null,
    consecutiveSameRankCount:
        (json['consecutive_same_rank_count'] as num?)?.toInt() ?? 0,
    matchScores: parseIntKeyMap(json['match_scores']),
    tableLosses: parseIntKeyMap(json['table_losses']),
    activeSeatIndex: (json['active_seat_index'] as num?)?.toInt(),
    hasDrawnThisTurn: json['has_drawn_this_turn'] as bool? ?? false,
    uncoveredSixPending: json['uncovered_six_pending'] as bool? ?? false,
    winnerSeatIndex: (json['winner_seat_index'] as num?)?.toInt(),
    loserSeatIndices: parseIntList(json['loser_seat_indices']),
    roundEnd: roundEndRaw is Map<String, dynamic>
        ? parseRoundEndedEvent(roundEndRaw)
        : null,
    roundContinue: roundContinueRaw is Map<String, dynamic>
        ? parseRoundContinueState(roundContinueRaw)
        : null,
  );
}

/// Parses wire `player_view` matching `serializeMultiplayerPlayerView`.
MultiplayerPlayerView parseMultiplayerPlayerView(Map<String, dynamic> json) {
  final pauseRaw = json['pause_state'];
  final viewRaw = json['view'] as Map<String, dynamic>;

  return MultiplayerPlayerView(
    matchId: json['match_id'] as String,
    tableId: json['table_id'] as String,
    stateVersion: (json['state_version'] as num).toInt(),
    matchStatus: parseMultiplayerMatchStatus(json['match_status'] as String),
    pauseState: pauseRaw is Map<String, dynamic>
        ? parseMatchPauseState(pauseRaw)
        : null,
    handChannelTopic: json['hand_channel_topic'] as String,
    view: parseSanitizedPlayerView(viewRaw),
  );
}

/// Parses wire `MoveReceipt` matching `serializeMoveReceipt`.
MoveReceipt parseMoveReceipt(Map<String, dynamic> json) {
  final playerViewRaw = json['player_view'] as Map<String, dynamic>;
  return MoveReceipt(
    matchId: json['match_id'] as String,
    moveId: json['move_id'] as String,
    idempotentReplay: json['idempotent_replay'] as bool? ?? false,
    stateVersion: (json['state_version'] as num).toInt(),
    events: parseTurnEventList(json['events']),
    playerView: parseMultiplayerPlayerView(playerViewRaw),
  );
}

/// Parses `POST /game/:matchId/bot-move` response `data`.
BotMoveResult parseBotMoveResult(Map<String, dynamic> json) {
  final playerViewRaw = json['player_view'] as Map<String, dynamic>;
  return BotMoveResult(
    matchId: json['match_id'] as String,
    stateVersion: (json['state_version'] as num).toInt(),
    advanced: json['advanced'] as bool? ?? false,
    events: parseTurnEventList(json['events']),
    playerView: parseMultiplayerPlayerView(playerViewRaw),
  );
}

/// Parses `POST /game/:matchId/resume` response `data`.
ResumeMatchResult parseResumeMatchResult(Map<String, dynamic> json) {
  final playerViewRaw = json['player_view'] as Map<String, dynamic>;
  return ResumeMatchResult(
    resumed: json['resumed'] as bool? ?? false,
    playerView: parseMultiplayerPlayerView(playerViewRaw),
  );
}

/// Parses `POST /game/:matchId/abort` response `data`.
AbortMatchOutcome parseAbortMatchOutcome(Map<String, dynamic> json) {
  final outcome = json['outcome'] as String? ?? '';
  return switch (outcome) {
    'table_closed' => AbortMatchOutcome.tableClosed,
    'aborted_to_lobby' => AbortMatchOutcome.abortedToLobby,
    _ => throw FormatException('Unknown abort outcome: "$outcome".'),
  };
}
