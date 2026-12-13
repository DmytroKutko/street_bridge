import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';

/// Output of reducing a single [GameRealtimeEvent] onto [GameState].
final class RealtimeEventReduction {
  const RealtimeEventReduction({
    required this.state,
    required this.lastAppliedEventVersion,
    this.sfxToPlay = const <GameSfx>[],
    this.changed = true,
    this.shouldCancelAllTimers = false,
    this.shouldSyncPauseTimer = false,
  });

  final GameState state;
  final int lastAppliedEventVersion;
  final List<GameSfx> sfxToPlay;
  final bool changed;
  final bool shouldCancelAllTimers;
  final bool shouldSyncPauseTimer;
}

/// Pure reducer for all 8 [GameRealtimeEvent] subtypes.
RealtimeEventReduction reduceGameRealtimeEvent({
  required GameState current,
  required GameRealtimeEvent event,
  required int lastAppliedEventVersion,
  required ComputeDraftTurnUseCase computeDraft,
  required DateTime serverNow,
}) {
  switch (event) {
    case TurnResolvedRealtimeEvent():
      if (event.stateVersion <= lastAppliedEventVersion) {
        return RealtimeEventReduction(
          state: current,
          lastAppliedEventVersion: lastAppliedEventVersion,
          changed: false,
        );
      }
      final reduced = applyTurnEventBatch(
        current: current,
        events: event.events,
      );
      return RealtimeEventReduction(
        state: reduced.state,
        lastAppliedEventVersion: event.stateVersion,
        sfxToPlay: reduced.sfxToPlay,
      );

    case PlayerStateSyncedRealtimeEvent():
      final currentVersion = current.playerView?.stateVersion ?? 0;
      if (current.playerView != null && event.stateVersion <= currentVersion) {
        return RealtimeEventReduction(
          state: current,
          lastAppliedEventVersion: lastAppliedEventVersion,
          changed: false,
        );
      }
      final reduced = applyPlayerViewSnapshot(
        current: current,
        playerView: event.playerView,
        computeDraft: computeDraft,
        serverNow: serverNow,
      );
      return RealtimeEventReduction(
        state: reduced.state,
        lastAppliedEventVersion: lastAppliedEventVersion,
        sfxToPlay: reduced.sfxToPlay,
        shouldSyncPauseTimer: true,
      );

    case MatchPausedRealtimeEvent():
      final view = current.playerView;
      if (view == null) {
        return RealtimeEventReduction(
          state: current,
          lastAppliedEventVersion: lastAppliedEventVersion,
          changed: false,
        );
      }
      final reduced = applyPlayerViewSnapshot(
        current: current,
        playerView: view.copyWith(
          matchStatus: MultiplayerMatchStatus.paused,
          pauseState: event.pauseState,
          stateVersion: event.stateVersion,
        ),
        computeDraft: computeDraft,
        serverNow: serverNow,
        playTurnBellIfBecameMine: false,
      );
      return RealtimeEventReduction(
        state: reduced.state,
        lastAppliedEventVersion: lastAppliedEventVersion,
        shouldSyncPauseTimer: true,
      );

    case MatchResumedRealtimeEvent():
      final view = current.playerView;
      if (view == null) {
        return RealtimeEventReduction(
          state: current,
          lastAppliedEventVersion: lastAppliedEventVersion,
          changed: false,
        );
      }
      final reduced = applyPlayerViewSnapshot(
        current: current,
        playerView: view.copyWith(
          matchStatus: MultiplayerMatchStatus.inProgress,
          pauseState: null,
          stateVersion: event.stateVersion,
        ),
        computeDraft: computeDraft,
        serverNow: serverNow,
      );
      return RealtimeEventReduction(
        state: reduced.state,
        lastAppliedEventVersion: lastAppliedEventVersion,
        sfxToPlay: reduced.sfxToPlay,
        shouldSyncPauseTimer: true,
      );

    case MatchEndedRealtimeEvent():
      final view = current.playerView;
      if (view == null) {
        return RealtimeEventReduction(
          state: current,
          lastAppliedEventVersion: lastAppliedEventVersion,
          changed: false,
        );
      }
      final updatedView = view.copyWith(
        matchStatus: MultiplayerMatchStatus.finished,
        pauseState: null,
        stateVersion: event.stateVersion,
        view: SanitizedPlayerView(
          tableId: view.view.tableId,
          hostUserId: view.view.hostUserId,
          status: TableSessionStatus.matchFinished,
          viewerSeatIndex: view.view.viewerSeatIndex,
          matchNumber: event.matchNumber,
          matchStatus: MatchStatus.finished,
          roundNumber: view.view.roundNumber,
          hand: view.view.hand,
          players: view.view.players,
          drawDeckCount: view.view.drawDeckCount,
          topDiscardCard: view.view.topDiscardCard,
          activeSuit: view.view.activeSuit,
          topRank: view.view.topRank,
          consecutiveSameRankCount: view.view.consecutiveSameRankCount,
          matchScores: event.finalMatchScores,
          tableLosses: event.updatedTableLosses,
          activeSeatIndex: null,
          hasDrawnThisTurn: false,
          uncoveredSixPending: false,
          winnerSeatIndex: event.winnerSeatIndex,
          loserSeatIndices: event.loserSeatIndices,
          // Keep the final round tally (remaining hands / last move) from the
          // `round_ended` event that precedes `match_ended` on the table topic:
          // the same-version `player_state_synced` is skipped afterwards.
          roundEnd: current.roundSummary ?? view.view.roundEnd,
        ),
      );
      final viewerSeat = view.view.viewerSeatIndex;
      return RealtimeEventReduction(
        state: current.copyWith(
          status: GameStatus.finished,
          playerView: updatedView,
          pendingSuitPicker: false,
          isSubmittingMove: false,
        ),
        lastAppliedEventVersion: lastAppliedEventVersion,
        sfxToPlay: [
          if (event.loserSeatIndices.contains(viewerSeat))
            GameSfx.matchLose
          else
            GameSfx.matchWin,
        ],
        shouldSyncPauseTimer: true,
      );

    case MatchAbortedRealtimeEvent():
      return RealtimeEventReduction(
        state: current.copyWith(
          status: GameStatus.abortedToLobby,
          abortedReason: event.reason,
          removedUserIds: event.removedUserIds,
          pendingSuitPicker: false,
          isSubmittingMove: false,
        ),
        lastAppliedEventVersion: lastAppliedEventVersion,
        shouldCancelAllTimers: true,
      );

    case TableClosedRealtimeEvent():
      return RealtimeEventReduction(
        state: current.copyWith(
          status: GameStatus.tableClosed,
          abortedReason: event.reason,
          pendingSuitPicker: false,
          isSubmittingMove: false,
        ),
        lastAppliedEventVersion: lastAppliedEventVersion,
        shouldCancelAllTimers: true,
      );

    case MatchStartedRealtimeEvent():
      if (event.matchId == current.matchId) {
        return RealtimeEventReduction(
          state: current,
          lastAppliedEventVersion: lastAppliedEventVersion,
          changed: false,
        );
      }
      return RealtimeEventReduction(
        state: current.copyWith(nextMatchId: event.matchId),
        lastAppliedEventVersion: lastAppliedEventVersion,
      );

    // Connection signals carry no state; `GameBloc` turns them into a resync.
    case TableChannelRejoinedRealtimeEvent():
    case TableChannelAccessDeniedRealtimeEvent():
      return RealtimeEventReduction(
        state: current,
        lastAppliedEventVersion: lastAppliedEventVersion,
        changed: false,
      );
  }
}
