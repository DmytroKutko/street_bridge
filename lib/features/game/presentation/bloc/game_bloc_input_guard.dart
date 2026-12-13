part of 'game_bloc.dart';

/// Turns ignored taps and move requests into a logged reason and a hint.
///
/// Every refusal is logged to Talker with its reason so player reports such
/// as "my move did not register" can be diagnosed. Refusals the player can
/// act on (wait for the move in flight, wait for the turn, answer the suit
/// picker) also surface as [GameState.inputRejection]; the same hint is not
/// repeated within [GameBloc._rejectionHintCooldown].
extension _GameBlocInputGuard on GameBloc {
  /// Why a card tap or move request cannot run right now, or `null`.
  GameInputRejection? _blockingReason({bool pickerBlocks = true}) {
    if (state.isSubmittingMove) return GameInputRejection.moveInFlight;
    if (!state.isMyTurn) return GameInputRejection.notYourTurn;
    if (pickerBlocks && state.pendingSuitPicker) {
      return GameInputRejection.suitPickerOpen;
    }
    return null;
  }

  void _rejectInput(
    String action,
    GameInputRejection reason,
    Emitter<GameState> emit,
  ) {
    _playSfx(GameSfx.invalidMove);
    _talker.info(
      '[Game] $action ignored: ${reason.name} '
      '(v=${state.playerView?.stateVersion}, '
      'submitting=${state.isSubmittingMove}, myTurn=${state.isMyTurn})',
    );
    final now = DateTime.now();
    final lastAt = _lastRejectionAt;
    final repeated =
        reason == _lastRejection &&
        lastAt != null &&
        now.difference(lastAt) < GameBloc._rejectionHintCooldown;
    if (repeated) return;
    _lastRejection = reason;
    _lastRejectionAt = now;
    emit(state.copyWith(inputRejection: reason));
  }

  /// A rules refusal (card not playable, nothing to commit): the board already
  /// shows what is legal, so only the invalid sound plays.
  void _rejectByRules(String action, String detail) {
    _playSfx(GameSfx.invalidMove);
    _talker.debug('[Game] $action rejected by rules: $detail');
  }
}
