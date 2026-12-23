import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failure_message_key.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/connectivity_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/abort_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/advance_bot_turn_use_case.dart';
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
import 'package:talker_flutter/talker_flutter.dart';
import 'package:uuid/uuid.dart';

part 'game_bloc_bot_turns.dart';
part 'game_bloc_input_guard.dart';
part 'game_bloc_lifecycle.dart';
part 'game_bloc_round_continue.dart';
part 'game_bloc_snapshots.dart';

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
    this._advanceBotTurn,
    this._watchGameRealtime,
    this._watchTablePresence,
    this._computeDraftTurn,
    this._getServerNow,
    this._connectivityService,
    this._audioService,
    this._talker,
    this._analytics,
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
    this._advanceBotTurn,
    this._watchGameRealtime,
    this._watchTablePresence,
    this._computeDraftTurn,
    this._getServerNow,
    this._connectivityService,
    this._audioService,
    this._talker,
    this._analytics, {
    Duration graceDuration = const Duration(seconds: 15),
    Duration pauseTickInterval = const Duration(seconds: 1),
    Duration botHostDelay = BotTurnPacing.hostDelay,
    Duration botFallbackDelay = BotTurnPacing.fallbackDelay,
    Duration botRetryDelay = BotTurnPacing.retryDelay,
  }) : _timers = GameTimerCoordinator(
         graceDuration: graceDuration,
         pauseTickInterval: pauseTickInterval,
         botHostDelay: botHostDelay,
         botFallbackDelay: botFallbackDelay,
         botRetryDelay: botRetryDelay,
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
  final AdvanceBotTurnUseCase _advanceBotTurn;
  final WatchGameRealtimeUseCase _watchGameRealtime;
  final WatchTablePresenceUseCase _watchTablePresence;
  final ComputeDraftTurnUseCase _computeDraftTurn;
  final GetServerNowUseCase _getServerNow;
  final ConnectivityService _connectivityService;
  final AudioService _audioService;
  final Talker _talker;
  final GameAnalytics _analytics;
  final GameTimerCoordinator _timers;
  int _lastAppliedEventVersion = 0;

  /// `moveId` of the move whose HTTP reply may release the submit lock.
  ///
  /// A newer `player_state_synced` can release the lock early and let the
  /// player start the next move; a late reply of the previous move must then
  /// neither release the new lock nor reset the new selection.
  String? _pendingMoveId;

  /// Last ignored-input hint, to avoid repeating it on rapid taps.
  GameInputRejection? _lastRejection;
  DateTime? _lastRejectionAt;
  static const Duration _rejectionHintCooldown = Duration(seconds: 2);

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
    // Move requests run concurrently but check `isSubmittingMove` first, so a
    // tap during a submit is logged and hinted instead of silently dropped.
    on<CommitTurnRequested>(_onCommitTurn, transformer: concurrent());
    on<JackSuitSelected>(_onJackSuitSelected, transformer: concurrent());
    on<JackSuitPickerDismissed>(
      (_, emit) => emit(state.copyWith(pendingSuitPicker: false)),
      transformer: sequential(),
    );
    on<DrawCardRequested>(_onDrawCard, transformer: concurrent());
    on<PassTurnRequested>(_onPassTurn, transformer: concurrent());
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
    on<BotTurnTicked>(_onBotTurnTicked, transformer: sequential());
    on<ToastCleared>((_, emit) => emit(state.copyWith(toastMessage: null)));
    on<InputRejectionCleared>(
      (_, emit) => emit(state.copyWith(inputRejection: null)),
    );
    on<LastMoveToggled>((_, emit) {
      if (state.playerView?.view.topDiscardCard == null) return;
      emit(state.copyWith(isLastMoveVisible: !state.isLastMoveVisible));
    });
    on<LastMoveHidden>(
      (_, emit) => emit(state.copyWith(isLastMoveVisible: false)),
    );
  }

  void _onCardTapped(CardTapped event, Emitter<GameState> emit) {
    if (state.playerView == null) return;
    final reason = _blockingReason();
    if (reason != null) {
      _rejectInput('card tap', reason, emit);
      return;
    }
    final next = reduceCardTap(
      state: state,
      card: event.card,
      computeDraft: _computeDraftTurn,
    );
    if (next == null) {
      _rejectByRules('card tap', '${event.card} is not selectable');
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
    if (view == null) return;
    final reason = _blockingReason();
    if (reason != null) {
      _rejectInput('commit', reason, emit);
      return;
    }
    if (!state.draftTurn.canCommit) {
      _rejectByRules('commit', 'draft is not committable');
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
    final moveId = _uuid.v4();
    await _submitMove(
      emit,
      moveId,
      () => _playTurn(
        PlayTurnParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          cards: selectedCards,
          declaredSuit: autoDeclaredSuit,
          moveId: moveId,
        ),
      ),
    );
  }

  Future<void> _onJackSuitSelected(
    JackSuitSelected event,
    Emitter<GameState> emit,
  ) async {
    final view = state.playerView;
    if (view == null) return;
    final reason = _blockingReason(pickerBlocks: false);
    if (reason != null) {
      _rejectInput('suit pick', reason, emit);
      return;
    }
    if (!state.draftTurn.canCommit) {
      _rejectByRules('suit pick', 'draft is not committable');
      return;
    }
    emit(state.copyWith(pendingSuitPicker: false));
    final moveId = _uuid.v4();
    await _submitMove(
      emit,
      moveId,
      () => _playTurn(
        PlayTurnParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          cards: state.draftTurn.selectedCards,
          declaredSuit: event.suit,
          moveId: moveId,
        ),
      ),
    );
  }

  Future<void> _onDrawCard(DrawCardRequested _, Emitter<GameState> emit) async {
    final view = state.playerView;
    if (view == null) return;
    final reason = _blockingReason(pickerBlocks: false);
    if (reason != null) {
      _rejectInput('draw', reason, emit);
      return;
    }
    if (!state.canDraw) {
      _rejectByRules('draw', 'not allowed right now');
      return;
    }
    final moveId = _uuid.v4();
    await _submitMove(
      emit,
      moveId,
      () => _drawCard(
        DrawCardParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          moveId: moveId,
        ),
      ),
    );
  }

  Future<void> _onPassTurn(PassTurnRequested _, Emitter<GameState> emit) async {
    final view = state.playerView;
    if (view == null) return;
    final reason = _blockingReason(pickerBlocks: false);
    if (reason != null) {
      _rejectInput('pass', reason, emit);
      return;
    }
    if (!state.canPass) {
      _rejectByRules('pass', 'not allowed right now');
      return;
    }
    final moveId = _uuid.v4();
    await _submitMove(
      emit,
      moveId,
      () => _passTurn(
        PassTurnParams(
          matchId: view.matchId,
          expectedVersion: view.stateVersion,
          moveId: moveId,
        ),
      ),
    );
  }

  /// Every emission may start, move or end a bot turn, whichever path
  /// (snapshot, Realtime event, pause) produced it.
  @override
  void onChange(Change<GameState> change) {
    super.onChange(change);
    _syncBotTurnTimer(change.nextState);
    _reportMatchEnd(change);
  }

  @override
  Future<void> close() {
    _timers.cancelAll();
    return super.close();
  }
}
