import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/connectivity_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/abort_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/continue_round_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/draw_card_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/get_match_state_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/get_server_now_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/pass_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/pause_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/play_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/resume_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/watch_game_realtime_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/watch_table_presence_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_event.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_realtime_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_timer_coordinator.dart';
import 'package:uuid/uuid.dart';

part 'game_bloc_lifecycle.dart';
part 'game_bloc_round_continue.dart';

/// Coordinates authoritative multiplayer gameplay, 0ms local draft rules hints,
/// 15s disconnect grace, server-synced 120s pause countdowns, and SFX triggers.
@injectable
final class GameBloc extends Bloc<GameEvent, GameState> {
  GameBloc(
    this._getMatchState,
    this._playTurn,
    this._drawCard,
    this._passTurn,
    this._pauseMatch,
    this._resumeMatch,
    this._abortMatch,
    this._continueRound,
    this._watchGameRealtime,
    this._watchTablePresence,
    this._computeDraftTurn,
    this._getServerNow,
    this._connectivityService,
    this._audioService,
  ) : _timers = GameTimerCoordinator(
        graceDuration: const Duration(seconds: 15),
        pauseTickInterval: const Duration(seconds: 1),
      ),
      super(const GameState()) {
    _registerHandlers();
  }

  @visibleForTesting
  GameBloc.forTest(
    this._getMatchState,
    this._playTurn,
    this._drawCard,
    this._passTurn,
    this._pauseMatch,
    this._resumeMatch,
    this._abortMatch,
    this._continueRound,
    this._watchGameRealtime,
    this._watchTablePresence,
    this._computeDraftTurn,
    this._getServerNow,
    this._connectivityService,
    this._audioService, {
    Duration graceDuration = const Duration(seconds: 15),
    Duration pauseTickInterval = const Duration(seconds: 1),
  }) : _timers = GameTimerCoordinator(
         graceDuration: graceDuration,
         pauseTickInterval: pauseTickInterval,
       ),
       super(const GameState()) {
    _registerHandlers();
  }

  static const Uuid _uuid = Uuid();
  final GetMatchStateUseCase _getMatchState;
  final PlayTurnUseCase _playTurn;
  final DrawCardUseCase _drawCard;
  final PassTurnUseCase _passTurn;
  final PauseMatchUseCase _pauseMatch;
  final ResumeMatchUseCase _resumeMatch;
  final AbortMatchUseCase _abortMatch;
  final ContinueRoundUseCase _continueRound;
  final WatchGameRealtimeUseCase _watchGameRealtime;
  final WatchTablePresenceUseCase _watchTablePresence;
  final ComputeDraftTurnUseCase _computeDraftTurn;
  final GetServerNowUseCase _getServerNow;
  final ConnectivityService _connectivityService;
  final AudioService _audioService;
  final GameTimerCoordinator _timers;
  int _lastAppliedEventVersion = 0;

  /// Last automatic Continue sent after the round results AFK deadline.
  DateTime? _lastAutoContinueAt;

  /// Last `GameStarted` request, replayed by `GameRetryRequested`.
  GameStarted? _lastStart;

  DateTime get _serverNow =>
      _getServerNow(const NoParams()).getOrElse((_) => DateTime.now().toUtc());

  void _registerHandlers() {
    on<GameStarted>(_onGameStarted, transformer: restartable());
    on<CardTapped>(_onCardTapped, transformer: sequential());
    on<ClearDraftTapped>(_onClearDraft, transformer: sequential());
    on<CommitTurnRequested>(_onCommitTurn, transformer: droppable());
    on<JackSuitSelected>(_onJackSuitSelected, transformer: droppable());
    on<JackSuitPickerDismissed>(
      (_, emit) => emit(state.copyWith(pendingSuitPicker: false)),
      transformer: sequential(),
    );
    on<DrawCardRequested>(_onDrawCard, transformer: droppable());
    on<PassTurnRequested>(_onPassTurn, transformer: droppable());
    on<PresenceLeftDetected>(_onPresenceLeft, transformer: sequential());
    on<PresenceJoinedDetected>(
      (event, _) => _timers.cancelGraceTimer(event.userId),
      transformer: sequential(),
    );
    on<PresenceGraceExpired>(_onPresenceGraceExpired, transformer: droppable());
    on<PauseTicked>(_onPauseTicked, transformer: sequential());
    on<AbortMatchRequested>(_onAbortMatch, transformer: droppable());
    on<ResumeMatchRequested>(_onResumeMatch, transformer: droppable());
    on<GameRetryRequested>((_, _) {
      final last = _lastStart;
      if (last == null) return;
      add(GameStarted(tableId: last.tableId, matchId: last.matchId));
    });
    on<RoundContinueRequested>(
      _onRoundContinueRequested,
      transformer: droppable(),
    );
    on<RoundContinueTicked>(_onRoundContinueTicked, transformer: droppable());
    on<ToastCleared>((_, emit) => emit(state.copyWith(toastMessage: null)));
  }

  void _onCardTapped(CardTapped event, Emitter<GameState> emit) {
    final next = reduceCardTap(
      state: state,
      card: event.card,
      computeDraft: _computeDraftTurn,
    );
    if (next == null) {
      _playSfx(GameSfx.invalidMove);
      return;
    }
    emit(next);
  }

  void _onClearDraft(ClearDraftTapped _, Emitter<GameState> emit) {
    final view = state.playerView;
    if (view == null) return;
    emit(
      state.copyWith(
        draftTurn: computeDraftTurn(_computeDraftTurn, view, const []),
        pendingSuitPicker: false,
      ),
    );
  }

  Future<void> _onCommitTurn(
    CommitTurnRequested _,
    Emitter<GameState> emit,
  ) async {
    final view = state.playerView;
    if (view == null || !state.draftTurn.canCommit) {
      _playSfx(GameSfx.invalidMove);
      return;
    }
    if (state.draftTurn.requiresSuitSelection) {
      emit(state.copyWith(pendingSuitPicker: true));
      return;
    }
    final selectedCards = state.draftTurn.selectedCards;
    // When finishing the hand on a Jack, suit selection is skipped in UI and
    // we satisfy the authoritative rule validator using the Jack's own suit.
    final autoDeclaredSuit =
        selectedCards.isNotEmpty && selectedCards.last.rank == CardRank.jack
        ? selectedCards.last.suit
        : null;
    await _submitMove(
      emit,
      () => _playTurn(
        PlayTurnParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          cards: selectedCards,
          declaredSuit: autoDeclaredSuit,
          moveId: _uuid.v4(),
        ),
      ),
    );
  }

  Future<void> _onJackSuitSelected(
    JackSuitSelected event,
    Emitter<GameState> emit,
  ) async {
    final view = state.playerView;
    if (view == null || !state.draftTurn.canCommit) return;
    emit(state.copyWith(pendingSuitPicker: false));
    await _submitMove(
      emit,
      () => _playTurn(
        PlayTurnParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          cards: state.draftTurn.selectedCards,
          declaredSuit: event.suit,
          moveId: _uuid.v4(),
        ),
      ),
    );
  }

  Future<void> _onDrawCard(DrawCardRequested _, Emitter<GameState> emit) async {
    final view = state.playerView;
    if (view == null || !state.canDraw) {
      _playSfx(GameSfx.invalidMove);
      return;
    }
    await _submitMove(
      emit,
      () => _drawCard(
        DrawCardParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          moveId: _uuid.v4(),
        ),
      ),
    );
  }

  Future<void> _onPassTurn(PassTurnRequested _, Emitter<GameState> emit) async {
    final view = state.playerView;
    if (view == null || !state.canPass) {
      _playSfx(GameSfx.invalidMove);
      return;
    }
    await _submitMove(
      emit,
      () => _passTurn(
        PassTurnParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          moveId: _uuid.v4(),
        ),
      ),
    );
  }

  @override
  Future<void> close() {
    _timers.cancelAll();
    return super.close();
  }
}
