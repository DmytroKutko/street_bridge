import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/features/game/domain/entities/draft_turn_state.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';

/// Pure reduction output bundling the next [GameState] and optional SFX cue.
final class GameReduction {
  const GameReduction({
    required this.state,
    this.sfxToPlay = const <GameSfx>[],
  });

  final GameState state;
  final List<GameSfx> sfxToPlay;
}

/// Maps authoritative [MultiplayerMatchStatus] to presentation [GameStatus].
GameStatus mapMatchStatusToGameStatus(MultiplayerMatchStatus matchStatus) =>
    switch (matchStatus) {
      MultiplayerMatchStatus.inProgress => GameStatus.active,
      MultiplayerMatchStatus.paused => GameStatus.paused,
      MultiplayerMatchStatus.finished => GameStatus.finished,
      MultiplayerMatchStatus.aborted => GameStatus.abortedToLobby,
    };

/// Computes clamped remaining pause countdown seconds from server-aligned UTC time.
int computePauseRemainingSeconds(
  MatchPauseState? pauseState,
  DateTime serverNow,
) {
  if (pauseState == null) {
    return 0;
  }
  final diffMs =
      pauseState.pauseExpiresAt.toUtc().millisecondsSinceEpoch -
      serverNow.toUtc().millisecondsSinceEpoch;
  if (diffMs <= 0) {
    return 0;
  }
  return (diffMs / 1000).ceil();
}

/// Extracts the latest [RoundEndedEvent] in a turn event batch, if any.
RoundEndedEvent? extractRoundEndedEvent(List<TurnEvent> events) {
  for (var i = events.length - 1; i >= 0; i -= 1) {
    final event = events[i];
    if (event is RoundEndedEvent) {
      return event;
    }
  }
  return null;
}

/// Returns true when [events] contains a 4-of-a-kind Bridge! trigger.
bool containsBridgeEvent(List<TurnEvent> events) {
  for (final event in events) {
    if (event is CardsPlayedEvent && event.consecutiveSameRankCount >= 4) {
      return true;
    }
    if (event is RoundEndedEvent && event.reason == RoundEndReason.bridge) {
      return true;
    }
  }
  return false;
}

/// Computes `matchWin` or `matchLose` SFX when [events] includes [MatchEndedEvent].
GameSfx? matchEndSfxForViewer(List<TurnEvent> events, int? viewerSeatIndex) {
  if (viewerSeatIndex == null) return null;
  for (final event in events) {
    if (event is MatchEndedEvent) {
      if (event.winnerSeatIndex == viewerSeatIndex) {
        return GameSfx.matchWin;
      }
      if (event.loserSeatIndices.contains(viewerSeatIndex)) {
        return GameSfx.matchLose;
      }
      return GameSfx.matchWin;
    }
  }
  return null;
}

/// Computes local [DraftTurnState] cleanly through [ComputeDraftTurnUseCase].
DraftTurnState computeDraftTurn(
  ComputeDraftTurnUseCase computeDraft,
  MultiplayerPlayerView playerView,
  List<PlayingCard> selectedCards,
) {
  return computeDraft(
    ComputeDraftTurnParams(
      playerView: playerView,
      selectedCards: selectedCards,
    ),
  ).getOrElse((_) => const DraftTurnState());
}

/// Whole seconds left before the server auto-continues the round results.
int computeRoundContinueRemainingSeconds(
  RoundContinueState? gate,
  DateTime serverNow,
) {
  final deadline = gate?.deadlineAt;
  if (deadline == null) return 0;
  final remainingMs = deadline.difference(serverNow).inMilliseconds;
  if (remainingMs <= 0) return 0;
  return (remainingMs / 1000).ceil();
}

/// Applies an authoritative [MultiplayerPlayerView] snapshot onto [current].
GameReduction applyPlayerViewSnapshot({
  required GameState current,
  required MultiplayerPlayerView playerView,
  required ComputeDraftTurnUseCase computeDraft,
  required DateTime serverNow,
  List<TurnEvent>? events,
  bool clearFailure = true,
  bool playTurnBellIfBecameMine = true,
}) {
  final wasMyTurn = current.isMyTurn;
  final nextStatus = mapMatchStatusToGameStatus(playerView.matchStatus);
  final nextDraft = computeDraftTurn(
    computeDraft,
    playerView,
    const <PlayingCard>[],
  );
  final pauseRemaining = nextStatus == GameStatus.paused
      ? computePauseRemainingSeconds(playerView.pauseState, serverNow)
      : 0;

  final sfx = <GameSfx>[];
  if (playTurnBellIfBecameMine && !wasMyTurn && playerView.isMyTurn) {
    sfx.add(GameSfx.turnBell);
  }

  var nextBatchId = current.eventBatchId;
  var nextEvents = current.latestEvents;
  var nextRoundSummary = current.roundSummary;

  if (events != null && events.isNotEmpty) {
    nextBatchId += 1;
    nextEvents = List<TurnEvent>.unmodifiable(events);
    final ended = extractRoundEndedEvent(events);
    if (ended != null) {
      nextRoundSummary = ended;
    }
    if (containsBridgeEvent(events)) {
      sfx.add(GameSfx.bridgeFanfare);
    }
    final endSfx = matchEndSfxForViewer(
      events,
      playerView.view.viewerSeatIndex,
    );
    if (endSfx != null) {
      sfx.add(endSfx);
    }
  }

  // The server snapshot is authoritative for the round results gate: show
  // its summary while awaiting confirmations, hide it once the next round is
  // dealt (the match-finished overlay owns the final results).
  final view = playerView.view;
  final previousView = current.playerView;
  final isSameRound =
      previousView != null &&
      previousView.matchId == playerView.matchId &&
      previousView.view.roundNumber == view.roundNumber;
  final lastPlayedMove =
      lastCardsPlayed(events) ?? (isSameRound ? current.lastPlayedMove : null);
  // A new move (events or a newer version) replaces what the panel shows.
  final keepsLastMovePanel =
      (events == null || events.isEmpty) &&
      previousView?.stateVersion == playerView.stateVersion;

  if (view.isAwaitingRoundContinue) {
    nextRoundSummary = view.roundEnd ?? nextRoundSummary;
  } else if (nextStatus != GameStatus.finished) {
    nextRoundSummary = null;
  }

  return GameReduction(
    state: current.copyWith(
      status: nextStatus,
      playerView: playerView,
      draftTurn: nextDraft,
      pendingSuitPicker: false,
      isSubmittingMove: false,
      latestEvents: nextEvents,
      eventBatchId: nextBatchId,
      lastPlayedMove: lastPlayedMove,
      isLastMoveVisible: current.isLastMoveVisible && keepsLastMovePanel,
      roundSummary: nextRoundSummary,
      pauseRemainingSeconds: pauseRemaining,
      roundContinueRemainingSeconds: computeRoundContinueRemainingSeconds(
        view.roundContinue,
        serverNow,
      ),
      failure: clearFailure ? null : current.failure,
    ),
    sfxToPlay: sfx,
  );
}

/// Applies a public [TurnEvent] batch (e.g. `turn_resolved`) without overwriting private hand.
GameReduction applyTurnEventBatch({
  required GameState current,
  required List<TurnEvent> events,
}) {
  if (events.isEmpty) {
    return GameReduction(state: current);
  }

  final sfx = <GameSfx>[];
  if (containsBridgeEvent(events)) {
    sfx.add(GameSfx.bridgeFanfare);
  }
  final endSfx = matchEndSfxForViewer(
    events,
    current.playerView?.view.viewerSeatIndex,
  );
  if (endSfx != null) {
    sfx.add(endSfx);
  }

  final ended = extractRoundEndedEvent(events);
  return GameReduction(
    state: current.copyWith(
      latestEvents: List<TurnEvent>.unmodifiable(events),
      eventBatchId: current.eventBatchId + 1,
      lastPlayedMove: lastCardsPlayed(events) ?? current.lastPlayedMove,
      isLastMoveVisible: false,
      roundSummary: ended ?? current.roundSummary,
    ),
    sfxToPlay: sfx,
  );
}

/// The last card play in [events] (one move commits at most one), if any.
CardsPlayedEvent? lastCardsPlayed(List<TurnEvent>? events) {
  if (events == null) return null;
  return events.whereType<CardsPlayedEvent>().lastOrNull;
}
