part of 'game_bloc.dart';

/// Move submission and authoritative snapshot application.
///
/// The submit lock (`isSubmittingMove`) belongs to one move (`moveId`): only
/// that move's reply, or a newer snapshot, releases it, and a snapshot of a
/// version the bloc already holds never resets the player's selection.
extension _GameBlocSnapshots on GameBloc {
  Future<void> _submitMove(
    Emitter<GameState> emit,
    String moveId,
    Future<Either<Failure, MoveReceipt>> Function() action,
  ) async {
    _pendingMoveId = moveId;
    emit(state.copyWith(isSubmittingMove: true, failure: null));
    final result = await action();
    await result.fold((failure) => _onMoveFailure(failure, moveId, emit), (
      receipt,
    ) async {
      // `turn_resolved` is usually broadcast before the HTTP reply arrives;
      // replaying its events again would re-run card flights and SFX.
      final alreadyAnimated = receipt.stateVersion <= _lastAppliedEventVersion;
      if (!alreadyAnimated) {
        _lastAppliedEventVersion = receipt.stateVersion;
      }
      _emitSnapshot(
        receipt.playerView,
        emit,
        events: alreadyAnimated ? null : receipt.events,
        forMoveId: moveId,
      );
    });
    if (_pendingMoveId == moveId) _pendingMoveId = null;
  }

  Future<void> _onMoveFailure(
    Failure failure,
    String moveId,
    Emitter<GameState> emit,
  ) async {
    _talker.warning('[Game] move $moveId refused: ${failure.code}');
    if (failure is VersionConflictFailure || failure is MatchPausedFailure) {
      final resync = failure is VersionConflictFailure
          ? failure.resyncPayload
          : (failure as MatchPausedFailure).resyncPayload;
      if (resync is MultiplayerPlayerView) {
        _emitSnapshot(resync, emit, playTurnBell: false, forMoveId: moveId);
        return;
      }
      if (state.matchId != null) {
        final fetched = await _getMatchState(
          GetMatchStateParams(matchId: state.matchId!),
        );
        fetched.fold(
          (err) => emit(
            state.copyWith(
              isSubmittingMove: _keepsLockAfter(moveId),
              failure: err,
            ),
          ),
          (view) => _emitSnapshot(view, emit, forMoveId: moveId),
        );
        return;
      }
    }
    if (failure is RuleFailure) {
      _playSfx(GameSfx.invalidMove);
    }
    emit(
      state.copyWith(
        isSubmittingMove: _keepsLockAfter(moveId),
        failure: failure,
        // Toasts carry translation keys: never the raw (English) message.
        toastMessage: failureMessageKey(failure),
      ),
    );
  }

  /// Whether the submit lock must survive the end of move [moveId]: only
  /// when a later move took the lock over meanwhile.
  bool _keepsLockAfter(String moveId) =>
      state.isSubmittingMove && _pendingMoveId != moveId;

  /// Applies an authoritative snapshot unless the bloc already holds that
  /// version (or a newer one).
  ///
  /// [forMoveId] marks the reply to a submitted move: an older or equal
  /// version then only ends that move (releases its submit lock, plays its
  /// events once) and keeps the player's current selection and suit picker.
  void _emitSnapshot(
    MultiplayerPlayerView view,
    Emitter<GameState> emit, {
    List<TurnEvent>? events,
    Set<String>? presentIds,
    bool playTurnBell = true,
    String? forMoveId,
  }) {
    final current = state.playerView;
    if (current != null &&
        current.matchId == view.matchId &&
        view.stateVersion <= current.stateVersion) {
      _settleKnownSnapshot(view, emit, events: events, forMoveId: forMoveId);
      return;
    }
    final base = presentIds == null
        ? state
        : state.copyWith(presentUserIds: presentIds);
    final reduced = applyPlayerViewSnapshot(
      current: base,
      playerView: view,
      computeDraft: _computeDraftTurn,
      serverNow: _serverNow,
      events: events,
      playTurnBellIfBecameMine: playTurnBell,
    );
    emit(reduced.state);
    _syncPauseTimer(reduced.state);
    _playSfxList(reduced.sfxToPlay);
  }

  /// A snapshot of a version we already hold (typically the HTTP reply that
  /// arrives after `player_state_synced`): re-applying it would wipe the
  /// draft the player built since, so it only settles its own move.
  void _settleKnownSnapshot(
    MultiplayerPlayerView view,
    Emitter<GameState> emit, {
    List<TurnEvent>? events,
    String? forMoveId,
  }) {
    var next = state;
    final isSameVersion = view.stateVersion == state.playerView?.stateVersion;
    if (isSameVersion && events != null && events.isNotEmpty) {
      final reduced = applyTurnEventBatch(current: next, events: events);
      next = reduced.state;
      _playSfxList(reduced.sfxToPlay);
    }
    final ownsLock = forMoveId != null && forMoveId == _pendingMoveId;
    if (next.isSubmittingMove && ownsLock) {
      next = next.copyWith(isSubmittingMove: false);
    }
    _talker.debug(
      '[Game] kept selection: snapshot v${view.stateVersion} '
      '(have v${state.playerView?.stateVersion}, '
      'move=${forMoveId ?? '-'}, releasedLock=${ownsLock && state.isSubmittingMove})',
    );
    if (next != state) emit(next);
  }
}
