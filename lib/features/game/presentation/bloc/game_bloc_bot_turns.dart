part of 'game_bloc.dart';

/// Client-driven pacing of server-side bot turns.
///
/// Bots live on the server, but Edge Functions cannot schedule work, so every
/// human client nudges `POST /game/:matchId/bot-move` while a bot holds the
/// turn: the host after [BotTurnPacing.hostDelay], other players after
/// [BotTurnPacing.fallbackDelay] in case the host's nudge is lost. The server
/// is idempotent per `expected_version`, so duplicate nudges are harmless.
extension _GameBlocBotTurns on GameBloc {
  /// State version a bot turn should be driven for, or `null` when no bot
  /// move is due (no match, paused/finished, round results gate, human turn).
  int? _dueBotTurnVersion(GameState current) {
    final mpView = current.playerView;
    if (mpView == null ||
        current.status != GameStatus.active ||
        mpView.matchStatus != MultiplayerMatchStatus.inProgress ||
        mpView.view.isAwaitingRoundContinue) {
      return null;
    }
    final activeSeat = mpView.view.activeSeatIndex;
    if (activeSeat == null) return null;
    final seat = mpView.seatByIndex(activeSeat);
    return seat != null && seat.isBot ? mpView.stateVersion : null;
  }

  void _syncBotTurnTimer(GameState next) {
    _timers.syncBotTurnTimer(
      version: _dueBotTurnVersion(next),
      delay: next.isViewerHost
          ? _timers.botHostDelay
          : _timers.botFallbackDelay,
      onTick: (version) => add(BotTurnTicked(version)),
    );
  }

  Future<void> _onBotTurnTicked(
    BotTurnTicked event,
    Emitter<GameState> emit,
  ) async {
    final matchId = state.matchId;
    if (matchId == null || _dueBotTurnVersion(state) != event.stateVersion) {
      // Stale tick: the newer version (if any) has its own timer.
      return;
    }
    final result = await _advanceBotTurn(
      AdvanceBotTurnParams(
        matchId: matchId,
        expectedVersion: event.stateVersion,
      ),
    );
    result.fold(
      (failure) => _talker.debug(
        '[Game] bot-move v${event.stateVersion} failed: ${failure.code}',
      ),
      (reply) => _applyBotMoveReply(reply, emit),
    );
    if (isClosed || _dueBotTurnVersion(state) != event.stateVersion) return;
    // Still the same bot turn: the server did not advance (lost race, lag or
    // an error), so nudge again — never faster than the retry delay.
    _timers.scheduleBotTurn(
      version: event.stateVersion,
      delay: _timers.botRetryDelay,
      onTick: (version) => add(BotTurnTicked(version)),
    );
  }

  void _applyBotMoveReply(BotMoveResult reply, Emitter<GameState> emit) {
    // `turn_resolved` usually arrives over Realtime first; replaying its
    // events would re-run card flights and SFX.
    final alreadyAnimated = reply.stateVersion <= _lastAppliedEventVersion;
    if (reply.advanced && !alreadyAnimated) {
      _lastAppliedEventVersion = reply.stateVersion;
    }
    _emitSnapshot(
      reply.playerView,
      emit,
      events: reply.advanced && !alreadyAnimated ? reply.events : null,
    );
  }

  /// Bots never join Realtime Presence, so presence deltas must not start a
  /// disconnect grace window (or a pause) for a bot seat.
  bool _isBotUserId(String userId) {
    final seats = state.playerView?.view.players ?? const [];
    return seats.any((seat) => seat.userId == userId && seat.isBot);
  }
}
