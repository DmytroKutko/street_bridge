import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/lobby/analytics/lobby_analytics.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/usecases/add_bot_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/cancel_invite_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/claim_bots_notice_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/close_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/invite_player_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/kick_player_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/play_again_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/search_players_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/start_match_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/watch_table_lobby_use_case.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc_transformers.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_realtime_reducer.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';

/// Manages private table lobby state, live player search, invitations,
/// host moderation, and Realtime `table:<tableId>` lifecycle transitions.
@injectable
final class LobbyBloc extends Bloc<LobbyEvent, LobbyState> {
  LobbyBloc(
    this._getCurrentSession,
    this._watchTableLobby,
    this._searchPlayers,
    this._invitePlayer,
    this._cancelInvite,
    this._kickPlayer,
    this._addBot,
    this._claimBotsNotice,
    this._startMatch,
    this._playAgain,
    this._leaveTable,
    this._closeTable,
    this._audioService,
    this._lobbyAnalytics,
    this._gameAnalytics,
  ) : super(const LobbyState()) {
    _registerHandlers(const Duration(milliseconds: 150));
  }

  @visibleForTesting
  LobbyBloc.withDebounce(
    this._getCurrentSession,
    this._watchTableLobby,
    this._searchPlayers,
    this._invitePlayer,
    this._cancelInvite,
    this._kickPlayer,
    this._addBot,
    this._claimBotsNotice,
    this._startMatch,
    this._leaveTable,
    this._closeTable,
    this._audioService,
    this._lobbyAnalytics,
    this._gameAnalytics, {
    this._playAgain,
    Duration searchDebounce = const Duration(milliseconds: 150),
  }) : super(const LobbyState()) {
    _registerHandlers(searchDebounce);
  }

  final GetCurrentSessionUseCase _getCurrentSession;
  final WatchTableLobbyUseCase _watchTableLobby;
  final SearchPlayersUseCase _searchPlayers;
  final InvitePlayerUseCase _invitePlayer;
  final CancelInviteUseCase _cancelInvite;
  final KickPlayerUseCase _kickPlayer;
  final AddBotUseCase _addBot;
  final ClaimBotsNoticeUseCase _claimBotsNotice;
  final StartMatchUseCase _startMatch;
  final PlayAgainUseCase? _playAgain;
  final LeaveTableUseCase _leaveTable;
  final CloseTableUseCase _closeTable;
  final AudioService _audioService;
  final LobbyAnalytics _lobbyAnalytics;
  final GameAnalytics _gameAnalytics;

  void _registerHandlers(Duration searchDebounce) {
    on<LobbySubscribed>(_onSubscribed, transformer: restartable());
    on<SearchDigitsChanged>(
      _onSearchDigitsChanged,
      transformer: debounceRestartable(searchDebounce),
    );
    on<PickerToggled>(_onPickerToggled, transformer: restartable());
    on<InvitePlayerRequested>(_onInvitePlayer, transformer: droppable());
    on<CancelInviteRequested>(_onCancelInvite, transformer: droppable());
    on<KickPlayerRequested>(_onKickPlayer, transformer: droppable());
    on<AddBotRequested>(_onAddBot, transformer: droppable());
    on<BotsNoticeDismissed>(
      (_, emit) => emit(state.copyWith(showBotsNotice: false)),
    );
    on<StartMatchRequested>(_onStartMatch, transformer: droppable());
    on<PlayAgainRequested>(_onPlayAgain, transformer: droppable());
    on<LeaveTableRequested>(_onLeaveTable, transformer: droppable());
    on<CloseTableRequested>(_onCloseTable, transformer: droppable());
    on<LobbySnapshotUpdated>(_onSnapshotUpdated, transformer: sequential());
  }

  Future<void> _onSubscribed(
    LobbySubscribed event,
    Emitter<LobbyState> emit,
  ) async {
    var activeLobby = event.initialLobby;
    var resolvedUserId = event.currentUserId ?? state.currentUserId;

    if (activeLobby == null) {
      emit(state.copyWith(status: LobbyStatus.loading, failure: null));
      final sessionRes = await _getCurrentSession(const NoParams());
      final failed = sessionRes.fold<bool>(
        (f) {
          emit(state.copyWith(status: LobbyStatus.failure, failure: f));
          return true;
        },
        (s) {
          resolvedUserId = s.profileUserId;
          activeLobby = s.activeTable;
          return false;
        },
      );
      if (failed) return;
      if (activeLobby == null) {
        emit(
          state.copyWith(
            status: LobbyStatus.closed,
            currentUserId: resolvedUserId,
          ),
        );
        return;
      }
    }

    emit(
      state.copyWith(
        status: LobbyStatus.ready,
        lobby: activeLobby,
        currentUserId: resolvedUserId,
        failure: null,
      ),
    );

    final seat = resolvedUserId == null
        ? null
        : activeLobby!.playerByUserId(resolvedUserId!);
    await emit.forEach<Either<Failure, LobbyRealtimeEvent>>(
      _watchTableLobby(
        WatchTableLobbyParams(
          tableId: event.tableId,
          userId: seat?.userId,
          displayName: seat?.displayName,
          seatIndex: seat?.seatIndex,
        ),
      ),
      onData: (either) => either.fold(
        (f) => state.copyWith(failure: f),
        (e) => _applyReduction(reduceLobbyRealtimeEvent(state, e)),
      ),
    );
  }

  LobbyState _applyReduction(({LobbyState state, bool playerJoined}) reduced) {
    if (reduced.playerJoined) {
      unawaited(_audioService.play(GameSfx.invitePing));
    }
    return reduced.state;
  }

  Future<void> _runSearch(
    String digits,
    Emitter<LobbyState> emit, {
    bool? isPickerOpen,
  }) async {
    emit(
      state.copyWith(
        isPickerOpen: isPickerOpen ?? state.isPickerOpen,
        searchDigits: digits,
        isSearching: true,
        failure: null,
      ),
    );
    final result = await _searchPlayers(SearchPlayersParams(digits: digits));
    result.fold(
      (failure) => emit(state.copyWith(isSearching: false, failure: failure)),
      (players) =>
          emit(state.copyWith(isSearching: false, searchResults: players)),
    );
  }

  Future<void> _onSearchDigitsChanged(
    SearchDigitsChanged e,
    Emitter<LobbyState> emit,
  ) => _runSearch(e.digits, emit);

  Future<void> _onPickerToggled(
    PickerToggled e,
    Emitter<LobbyState> emit,
  ) async {
    final nextOpen = e.isOpen ?? !state.isPickerOpen;
    if (!nextOpen) {
      emit(
        state.copyWith(
          isPickerOpen: false,
          searchDigits: '',
          isSearching: false,
        ),
      );
      return;
    }
    await _runSearch('', emit, isPickerOpen: true);
  }

  Future<void> _runMutation<T>(
    Emitter<LobbyState> emit,
    Future<Either<Failure, T>> Function(TableLobby lobby) action,
    LobbyState Function(T value) onSuccess,
  ) async {
    final lobby = state.lobby;
    if (lobby == null) return;
    emit(state.copyWith(isSubmittingAction: true, failure: null));
    final result = await action(lobby);
    result.fold(
      (failure) =>
          emit(state.copyWith(isSubmittingAction: false, failure: failure)),
      (value) => emit(onSuccess(value)),
    );
  }

  Future<void> _onInvitePlayer(
    InvitePlayerRequested e,
    Emitter<LobbyState> emit,
  ) => _runMutation(
    emit,
    (l) => _invitePlayer(
      InvitePlayerParams(tableId: l.tableId, inviteeUserId: e.inviteeUserId),
    ),
    (updated) {
      _lobbyAnalytics.inviteSent();
      return state.copyWith(
        isSubmittingAction: false,
        lobby: updated,
        isPickerOpen: false,
      );
    },
  );

  Future<void> _onCancelInvite(
    CancelInviteRequested e,
    Emitter<LobbyState> emit,
  ) => _runMutation(
    emit,
    (l) => _cancelInvite(
      CancelInviteParams(tableId: l.tableId, inviteId: e.inviteId),
    ),
    (updated) => state.copyWith(isSubmittingAction: false, lobby: updated),
  );

  Future<void> _onKickPlayer(KickPlayerRequested e, Emitter<LobbyState> emit) =>
      _runMutation(
        emit,
        (l) => _kickPlayer(
          KickPlayerParams(tableId: l.tableId, targetUserId: e.targetUserId),
        ),
        (updated) => state.copyWith(isSubmittingAction: false, lobby: updated),
      );

  Future<void> _onAddBot(AddBotRequested _, Emitter<LobbyState> emit) async {
    final lobby = state.lobby;
    if (lobby == null || lobby.openInviteSlotCount == 0) return;
    emit(state.copyWith(isSubmittingAction: true, failure: null));
    final result = await _addBot(AddBotParams(tableId: lobby.tableId));
    final updated = result.fold<TableLobby?>((failure) {
      emit(state.copyWith(isSubmittingAction: false, failure: failure));
      return null;
    }, (value) => value);
    if (updated == null) return;
    _lobbyAnalytics.botAdded(botCount: updated.botCount);
    final firstBot = await _claimBotsNotice(const NoParams());
    emit(
      state.copyWith(
        isSubmittingAction: false,
        lobby: updated,
        isPickerOpen: false,
        showBotsNotice:
            state.showBotsNotice || firstBot.getOrElse((_) => false),
      ),
    );
  }

  Future<void> _onStartMatch(StartMatchRequested _, Emitter<LobbyState> emit) =>
      _launchMatch(
        emit,
        (l) => _startMatch(StartMatchParams(tableId: l.tableId)),
      );

  Future<void> _onPlayAgain(
    PlayAgainRequested _,
    Emitter<LobbyState> emit,
  ) async {
    final useCase = _playAgain;
    if (useCase == null) return;
    await _launchMatch(
      emit,
      (l) => useCase(PlayAgainParams(tableId: l.tableId)),
    );
  }

  Future<void> _launchMatch(
    Emitter<LobbyState> emit,
    Future<Either<Failure, StartMatchResult>> Function(TableLobby lobby) call,
  ) async {
    if (!(state.lobby?.canStartMatch ?? false)) return;
    await _runMutation(
      emit,
      call,
      (started) => state.copyWith(
        isSubmittingAction: false,
        status: LobbyStatus.starting,
        lobby: started.lobby,
        startedMatchId: started.matchId,
        isPickerOpen: false,
      ),
    );
  }

  Future<void> _onLeaveTable(LeaveTableRequested _, Emitter<LobbyState> emit) =>
      _runMutation(
        emit,
        (l) => _leaveTable(LeaveTableParams(tableId: l.tableId)),
        (outcome) {
          _reportLeftMatch(state.isHost ? .hostLeft : .playerLeft);
          return state.copyWith(
            isSubmittingAction: false,
            status: LobbyStatus.closed,
            closedReason: outcome,
            isPickerOpen: false,
          );
        },
      );

  Future<void> _onCloseTable(CloseTableRequested _, Emitter<LobbyState> emit) =>
      _runMutation(
        emit,
        (l) => _closeTable(CloseTableParams(tableId: l.tableId)),
        (_) {
          _reportLeftMatch(MatchAbortReason.hostClosed);
          return state.copyWith(
            isSubmittingAction: false,
            status: LobbyStatus.closed,
            closedReason: 'host_closed',
            isPickerOpen: false,
          );
        },
      );

  /// Leaving closes this screen before `GameBloc` sees the abort. A match that
  /// already finished is ignored by [GameAnalytics].
  void _reportLeftMatch(MatchAbortReason reason) {
    final matchId = state.runningMatchId;
    if (matchId == null) return;
    _gameAnalytics.matchAborted(matchId: matchId, reason: reason);
  }

  /// `startedMatchId` is only set by a live start (host reply or Realtime
  /// event), never by loading a table whose match is already running.
  @override
  void onChange(Change<LobbyState> change) {
    super.onChange(change);
    final LobbyState(:lobby, startedMatchId: matchId) = change.nextState;
    if (lobby == null || matchId == null) return;
    if (matchId == change.currentState.startedMatchId) return;
    _gameAnalytics.matchStarted(
      matchId: matchId,
      playerCount: lobby.players.length,
      botCount: lobby.botCount,
    );
  }

  void _onSnapshotUpdated(LobbySnapshotUpdated e, Emitter<LobbyState> emit) =>
      emit(_applyReduction(reduceLobbySnapshot(state, e.lobby)));
}
