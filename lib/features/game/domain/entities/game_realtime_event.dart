import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Typed union of Supabase Realtime events on `table:<tableId>` and `hand:<matchId>:<secret>`.
sealed class GameRealtimeEvent extends Equatable {
  const GameRealtimeEvent();
}

/// Public gameplay transition emitted on `table:<tableId>` after a committed move.
final class TurnResolvedRealtimeEvent extends GameRealtimeEvent {
  const TurnResolvedRealtimeEvent({
    required this.stateVersion,
    required this.actorSeatIndex,
    required this.events,
  });

  final int stateVersion;
  final int actorSeatIndex;
  final List<TurnEvent> events;

  @override
  List<Object?> get props => [stateVersion, actorSeatIndex, events];
}

/// Private per-viewer snapshot emitted on `hand:<matchId>:<secret>`.
final class PlayerStateSyncedRealtimeEvent extends GameRealtimeEvent {
  const PlayerStateSyncedRealtimeEvent({
    required this.stateVersion,
    required this.playerView,
  });

  final int stateVersion;
  final MultiplayerPlayerView playerView;

  @override
  List<Object?> get props => [stateVersion, playerView];
}

/// Emitted on `table:<tableId>` when a seated participant drops past the 15s grace window.
final class MatchPausedRealtimeEvent extends GameRealtimeEvent {
  const MatchPausedRealtimeEvent({
    required this.stateVersion,
    required this.pauseState,
  });

  final int stateVersion;
  final MatchPauseState pauseState;

  @override
  List<Object?> get props => [stateVersion, pauseState];
}

/// Emitted on `table:<tableId>` once all disconnected players resume.
final class MatchResumedRealtimeEvent extends GameRealtimeEvent {
  const MatchResumedRealtimeEvent({
    required this.stateVersion,
    required this.resumedUserId,
  });

  final int stateVersion;
  final String resumedUserId;

  @override
  List<Object?> get props => [stateVersion, resumedUserId];
}

/// Emitted on `table:<tableId>` when a match concludes via `±125` rules.
final class MatchEndedRealtimeEvent extends GameRealtimeEvent {
  const MatchEndedRealtimeEvent({
    required this.stateVersion,
    required this.matchNumber,
    required this.reason,
    required this.winnerSeatIndex,
    required this.loserSeatIndices,
    required this.finalMatchScores,
    required this.updatedTableLosses,
  });

  final int stateVersion;
  final int matchNumber;
  final MatchEndReason reason;
  final int? winnerSeatIndex;
  final List<int> loserSeatIndices;
  final Map<int, int> finalMatchScores;
  final Map<int, int> updatedTableLosses;

  @override
  List<Object?> get props => [
    stateVersion,
    matchNumber,
    reason,
    winnerSeatIndex,
    loserSeatIndices,
    finalMatchScores,
    updatedTableLosses,
  ];
}

/// Emitted on `table:<tableId>` when a guest leaves/disconnects and match returns to lobby.
final class MatchAbortedRealtimeEvent extends GameRealtimeEvent {
  const MatchAbortedRealtimeEvent({
    required this.reason,
    required this.removedUserIds,
  });

  final String reason;
  final List<String> removedUserIds;

  @override
  List<Object?> get props => [reason, removedUserIds];
}

/// Emitted on `table:<tableId>` when the host closes/leaves/disconnects from the table.
final class TableClosedRealtimeEvent extends GameRealtimeEvent {
  const TableClosedRealtimeEvent({required this.reason});

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Emitted on `table:<tableId>` when a new match starts (initial start or Play Again).
final class MatchStartedRealtimeEvent extends GameRealtimeEvent {
  const MatchStartedRealtimeEvent({
    required this.matchId,
    required this.matchNumber,
    required this.stateVersion,
  });

  final String matchId;
  final int matchNumber;
  final int stateVersion;

  @override
  List<Object?> get props => [matchId, matchNumber, stateVersion];
}

/// Local signal: the table channel was subscribed again after a drop or app
/// suspension, so events may have been missed and state must be resynced.
final class TableChannelRejoinedRealtimeEvent extends GameRealtimeEvent {
  const TableChannelRejoinedRealtimeEvent();

  @override
  List<Object?> get props => const [];
}

/// Local signal: Realtime RLS refused the table channel, meaning the server
/// no longer considers this player seated (e.g. removed while offline).
final class TableChannelAccessDeniedRealtimeEvent extends GameRealtimeEvent {
  const TableChannelAccessDeniedRealtimeEvent();

  @override
  List<Object?> get props => const [];
}
