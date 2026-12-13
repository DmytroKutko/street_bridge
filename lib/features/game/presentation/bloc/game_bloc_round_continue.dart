part of 'game_bloc.dart';

/// Retry cadence for the automatic Continue once the AFK deadline passed
/// (absorbs client/server clock skew until the server deals the round).
const Duration _autoContinueRetryInterval = Duration(seconds: 3);

extension _RoundContinueHandlers on GameBloc {
  Future<void> _onRoundContinueRequested(
    RoundContinueRequested _,
    Emitter<GameState> emit,
  ) async {
    // Manual Continue is one-shot per seat; only the AFK tick re-sends.
    if (state.hasConfirmedRoundContinue) return;
    await _sendRoundContinue(emit);
  }

  /// Updates the server-synced countdown; at `0` the client nudges the
  /// server, which auto-confirms every silent seat and deals the next round.
  Future<void> _onRoundContinueTicked(
    RoundContinueTicked _,
    Emitter<GameState> emit,
  ) async {
    if (!state.isAwaitingRoundContinue || state.status != GameStatus.active) {
      _syncRoundContinueTimer(state);
      return;
    }
    final now = _serverNow;
    final remaining = computeRoundContinueRemainingSeconds(
      state.playerView?.view.roundContinue,
      now,
    );
    if (remaining != state.roundContinueRemainingSeconds) {
      emit(state.copyWith(roundContinueRemainingSeconds: remaining));
    }
    if (remaining > 0 ||
        state.playerView?.view.roundContinue?.deadlineAt == null) {
      return;
    }
    final last = _lastAutoContinueAt;
    if (last != null && now.difference(last) < _autoContinueRetryInterval) {
      return;
    }
    _lastAutoContinueAt = now;
    await _sendRoundContinue(emit);
  }

  Future<void> _sendRoundContinue(Emitter<GameState> emit) async {
    final view = state.playerView;
    if (view == null ||
        !state.isAwaitingRoundContinue ||
        state.isConfirmingRoundContinue) {
      return;
    }
    emit(state.copyWith(isConfirmingRoundContinue: true));
    final result = await _continueRound(
      ContinueRoundParams(matchId: view.matchId),
    );
    emit(state.copyWith(isConfirmingRoundContinue: false));
    await result.fold(
      // Continue never holds the move submit lock.
      (failure) => _onMoveFailure(failure, 'round-continue', emit),
      (nextView) async => _emitSnapshot(nextView, emit),
    );
  }

  void _syncRoundContinueTimer(GameState nextState) {
    final awaiting =
        nextState.isAwaitingRoundContinue &&
        nextState.status == GameStatus.active;
    if (!awaiting) _lastAutoContinueAt = null;
    _timers.syncRoundContinueTimer(
      isAwaiting: awaiting,
      onTick: () => add(const RoundContinueTicked()),
    );
  }
}
