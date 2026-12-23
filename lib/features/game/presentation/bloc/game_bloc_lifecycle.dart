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
      lastPlayedMove: null,
      isLastMoveVisible: false,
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

  void _onPresenceLeft(PresenceLeftDetected event, Emitter<GameState> _) {
    final isRunning =
        state.status == GameStatus.active || state.status == GameStatus.paused;
    if (event.userId == state.playerView?.viewerSeat?.userId ||
        !isRunning ||
        _isBotUserId(event.userId)) {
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
        !isRunning ||
        _isBotUserId(event.userId)) {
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
            toastMessage: failureMessageKey(failure),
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

  /// Reports a match only when it ends in front of the player: opening a table
  /// whose match is already over logs nothing.
  void _reportMatchEnd(Change<GameState> change) {
    final wasRunning =
        change.currentState.status == GameStatus.active ||
        change.currentState.status == GameStatus.paused;
    final next = change.nextState;
    final matchId = next.matchId;
    if (!wasRunning || matchId == null) return;
    switch (next.status) {
      case GameStatus.finished:
        final view = next.playerView!.view;
        _analytics.matchFinished(
          matchId: matchId,
          playerCount: view.players.length,
          botCount: view.players.where((player) => player.isBot).length,
          roundCount: view.roundNumber,
          isLoser: view.loserSeatIndices.contains(view.viewerSeatIndex),
        );
      case GameStatus.abortedToLobby || GameStatus.tableClosed:
        _analytics.matchAborted(
          matchId: matchId,
          reason: MatchAbortReason.fromWire(next.abortedReason),
        );
      case _:
        break;
    }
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
