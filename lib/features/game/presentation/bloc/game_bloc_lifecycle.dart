part of 'game_bloc.dart';

extension _GameBlocLifecycle on GameBloc {
  Future<void> _onGameStarted(
    GameStarted event,
    Emitter<GameState> emit,
  ) async {
    _timers.cancelAll();
    _lastAppliedEventVersion = 0;
    _lastStart = event;
    // Per-match state must not leak into the next match: a stale `nextMatchId`
    // would re-dispatch `GameStarted` for an aborted match on every emission.
    final reset = state.copyWith(
      nextMatchId: null,
      roundSummary: null,
      latestEvents: const [],
      removedUserIds: const [],
      abortedReason: null,
      failure: null,
    );
    if (reset != state) emit(reset);

    var view = event.initialPlayerView;
    if (view == null) {
      emit(state.copyWith(status: GameStatus.loading, failure: null));
      final loaded = await _getMatchState(
        GetMatchStateParams(matchId: event.matchId),
      );
      final failed = loaded.fold<bool>(
        (failure) {
          emit(state.copyWith(status: GameStatus.failure, failure: failure));
          return true;
        },
        (loadedView) {
          view = loadedView;
          return false;
        },
      );
      if (failed || view == null) return;
    }

    _emitSnapshot(
      view!,
      emit,
      presentIds: {for (final seat in view!.view.players) seat.userId},
      playTurnBell: false,
    );

    await Future.wait<void>([
      emit.onEach<Either<Failure, GameRealtimeEvent>>(
        _watchGameRealtime(
          WatchGameRealtimeParams(
            tableId: event.tableId,
            matchId: event.matchId,
            handChannelTopic: view!.handChannelTopic,
          ),
        ),
        onData: (res) => res.fold(
          (failure) => emit(state.copyWith(failure: failure)),
          (realtimeEvent) => _onRealtime(realtimeEvent, emit),
        ),
      ),
      emit.onEach<Either<Failure, TablePresenceSnapshot>>(
        _watchTablePresence(event.tableId),
        onData: (res) => res.fold((_) {}, (snap) => _onPresence(snap, emit)),
      ),
      emit.onEach<bool>(
        _connectivityService.watchOnline(),
        onData: (online) {
          final wasUnstable = state.isNetworkUnstable;
          emit(state.copyWith(isNetworkUnstable: !online));
          if (wasUnstable && online && state.matchId != null) {
            add(const ResumeMatchRequested());
          }
        },
      ),
    ]);
  }

  void _onRealtime(GameRealtimeEvent event, Emitter<GameState> emit) {
    if (event is TableChannelRejoinedRealtimeEvent ||
        event is TableChannelAccessDeniedRealtimeEvent) {
      // Broadcasts may have been missed while the channel was down (moves,
      // pause, abort, even our own removal): ask the server for the truth.
      add(const ResumeMatchRequested());
      return;
    }
    final reduced = reduceGameRealtimeEvent(
      current: state,
      event: event,
      lastAppliedEventVersion: _lastAppliedEventVersion,
      computeDraft: _computeDraftTurn,
      serverNow: _serverNow,
    );
    _lastAppliedEventVersion = reduced.lastAppliedEventVersion;
    if (!reduced.changed) return;
    if (reduced.shouldCancelAllTimers) {
      _timers.cancelAll();
    }
    emit(reduced.state);
    if (reduced.shouldSyncPauseTimer) {
      _syncPauseTimer(reduced.state);
    }
    _playSfxList(reduced.sfxToPlay);
  }

  void _onPresence(TablePresenceSnapshot snap, Emitter<GameState> emit) {
    emit(state.copyWith(presentUserIds: snap.presentUserIds));
    for (final id in snap.joinedUserIds) {
      add(PresenceJoinedDetected(id));
    }
    for (final id in snap.leftUserIds) {
      add(PresenceLeftDetected(id));
    }
  }

  Future<void> _submitMove(
    Emitter<GameState> emit,
    Future<Either<Failure, MoveReceipt>> Function() action,
  ) async {
    emit(state.copyWith(isSubmittingMove: true, failure: null));
    final result = await action();
    await result.fold((failure) => _onMoveFailure(failure, emit), (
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
      );
    });
  }

  Future<void> _onMoveFailure(Failure failure, Emitter<GameState> emit) async {
    if (failure is VersionConflictFailure || failure is MatchPausedFailure) {
      final resync = failure is VersionConflictFailure
          ? failure.resyncPayload
          : (failure as MatchPausedFailure).resyncPayload;
      if (resync is MultiplayerPlayerView) {
        _emitSnapshot(resync, emit, playTurnBell: false);
        return;
      }
      if (state.matchId != null) {
        final fetched = await _getMatchState(
          GetMatchStateParams(matchId: state.matchId!),
        );
        fetched.fold(
          (err) => emit(state.copyWith(isSubmittingMove: false, failure: err)),
          (view) => _emitSnapshot(view, emit),
        );
        return;
      }
    }
    if (failure is RuleFailure) {
      _playSfx(GameSfx.invalidMove);
    }
    emit(
      state.copyWith(
        isSubmittingMove: false,
        failure: failure,
        toastMessage: failure.message,
      ),
    );
  }

  void _onPresenceLeft(PresenceLeftDetected event, Emitter<GameState> _) {
    final isRunning =
        state.status == GameStatus.active || state.status == GameStatus.paused;
    if (event.userId == state.playerView?.viewerSeat?.userId || !isRunning) {
      return;
    }
    _timers.startGraceTimer(
      event.userId,
      () => add(PresenceGraceExpired(event.userId)),
    );
  }

  Future<void> _onPresenceGraceExpired(
    PresenceGraceExpired event,
    Emitter<GameState> emit,
  ) async {
    final matchId = state.matchId;
    final isRunning =
        state.status == GameStatus.active || state.status == GameStatus.paused;
    if (matchId == null ||
        state.presentUserIds.contains(event.userId) ||
        !isRunning) {
      return;
    }
    final res = await _pauseMatch(
      PauseMatchParams(matchId: matchId, disconnectedUserId: event.userId),
    );
    res.fold((_) {}, (pauseState) {
      final view = state.playerView;
      if (view != null) {
        _emitSnapshot(
          view.copyWith(
            matchStatus: MultiplayerMatchStatus.paused,
            pauseState: pauseState,
          ),
          emit,
          playTurnBell: false,
        );
      }
    });
  }

  void _onPauseTicked(PauseTicked _, Emitter<GameState> emit) {
    if (state.status != GameStatus.paused) {
      _syncPauseTimer(state);
      return;
    }
    final remaining = computePauseRemainingSeconds(
      state.playerView?.pauseState,
      _serverNow,
    );
    emit(state.copyWith(pauseRemainingSeconds: remaining));
    if (remaining <= 0 && !_timers.autoAbortTriggered) {
      _timers.autoAbortTriggered = true;
      add(const AbortMatchRequested(reason: 'disconnect_timeout'));
    }
  }

  Future<void> _onAbortMatch(
    AbortMatchRequested event,
    Emitter<GameState> emit,
  ) async {
    final matchId = state.matchId;
    if (matchId == null) return;
    emit(state.copyWith(isSubmittingMove: true, failure: null));
    final res = await _abortMatch(
      AbortMatchParams(matchId: matchId, reason: event.reason),
    );
    res.fold(
      (failure) {
        if (event.reason == 'disconnect_timeout') {
          _timers.autoAbortTriggered = false;
        }
        emit(
          state.copyWith(
            isSubmittingMove: false,
            failure: failure,
            toastMessage: failure.message,
          ),
        );
      },
      (outcome) {
        _timers.cancelAll();
        emit(
          state.copyWith(
            isSubmittingMove: false,
            status: outcome == AbortMatchOutcome.tableClosed
                ? GameStatus.tableClosed
                : GameStatus.abortedToLobby,
            abortedReason: event.reason,
          ),
        );
      },
    );
  }

  Future<void> _onResumeMatch(
    ResumeMatchRequested _,
    Emitter<GameState> emit,
  ) async {
    final matchId = state.matchId;
    if (matchId == null) return;
    final res = await _resumeMatch(ResumeMatchParams(matchId: matchId));
    await res.fold(
      (failure) => _onResumeFailure(failure, matchId, emit),
      (result) async => _emitSnapshot(result.playerView, emit),
    );
  }

  Future<void> _onResumeFailure(
    Failure failure,
    String matchId,
    Emitter<GameState> emit,
  ) async {
    final viewerId = state.playerView?.viewerSeat?.userId;
    if (failure.code == 'FORBIDDEN') {
      // The server removed us from the table while we were away.
      _timers.cancelAll();
      emit(
        state.copyWith(
          status: GameStatus.abortedToLobby,
          removedUserIds: [?viewerId],
          isSubmittingMove: false,
        ),
      );
      return;
    }
    if (failure.code == 'MATCH_NOT_PAUSED') {
      // Finished or aborted meanwhile: load the authoritative final state.
      final fetched = await _getMatchState(
        GetMatchStateParams(matchId: matchId),
      );
      fetched.fold(
        (err) => emit(state.copyWith(failure: err)),
        (view) => _emitSnapshot(view, emit, playTurnBell: false),
      );
      return;
    }
    emit(state.copyWith(failure: failure));
  }

  void _emitSnapshot(
    MultiplayerPlayerView view,
    Emitter<GameState> emit, {
    List<TurnEvent>? events,
    Set<String>? presentIds,
    bool playTurnBell = true,
  }) {
    final current = state.playerView;
    if (current != null &&
        current.matchId == view.matchId &&
        view.stateVersion < current.stateVersion) {
      // An older snapshot (slow receipt/resync) must never roll back a newer
      // `player_state_synced`; only release the submit lock.
      if (state.isSubmittingMove) {
        emit(state.copyWith(isSubmittingMove: false));
      }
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

  void _syncPauseTimer(GameState nextState) {
    _timers.syncPauseTimer(
      isPaused: nextState.status == GameStatus.paused,
      onTick: () => add(const PauseTicked()),
    );
    _syncRoundContinueTimer(nextState);
  }

  void _playSfx(GameSfx sfx) => unawaited(_audioService.play(sfx));

  void _playSfxList(List<GameSfx> list) {
    list.forEach(_playSfx);
  }
}
