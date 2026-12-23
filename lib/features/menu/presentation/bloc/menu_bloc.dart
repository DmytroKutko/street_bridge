import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/disconnect_guest_session_use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/lobby/analytics/lobby_analytics.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/usecases/create_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/respond_invite_use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/usecases/get_app_version_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/open_project_link_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/resume_paused_match_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_incoming_user_events_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_menu_connection_status_use_case.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_realtime_reducer.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';

/// Coordinates Main Menu session loading, live connectivity and `user:<uid>`
/// invitations, table creation, paused-match reconnect/leave, and guest exit.
@injectable
final class MenuBloc extends Bloc<MenuEvent, MenuState> {
  MenuBloc(
    this._authRepository,
    this._getAppVersion,
    this._getCurrentSession,
    this._watchConnectionStatus,
    this._watchIncomingUserEvents,
    this._createTable,
    this._resumePausedMatch,
    this._leaveTable,
    this._respondInvite,
    this._disconnectGuestSession,
    this._openProjectLink,
    this._audioService,
    this._lobbyAnalytics,
    this._gameAnalytics,
  ) : super(const MenuState()) {
    on<MenuStarted>(_onStarted, transformer: restartable());
    on<CreateTableRequested>(_onCreateTable, transformer: droppable());
    on<ReturnToTableRequested>(_onReturnToTable, transformer: droppable());
    on<ReconnectMatchRequested>(_onReconnectMatch, transformer: droppable());
    on<LeavePausedMatchRequested>(
      _onLeavePausedMatch,
      transformer: droppable(),
    );
    on<RespondInviteRequested>(_onRespondInvite, transformer: droppable());
    on<IncomingInviteExpired>(_onIncomingInviteExpired);
    on<OptionsModalToggled>(_onOptionsModalToggled);
    on<ExitAppRequested>(_onExitApp, transformer: droppable());
    on<ProjectLinkRequested>(_onProjectLink, transformer: droppable());
    on<MenuNavigationConsumed>(_onNavigationConsumed);
    on<MenuToastConsumed>(_onToastConsumed);
  }

  final AuthRepository _authRepository;
  final GetAppVersionUseCase _getAppVersion;
  final GetCurrentSessionUseCase _getCurrentSession;
  final WatchMenuConnectionStatusUseCase _watchConnectionStatus;
  final WatchIncomingUserEventsUseCase _watchIncomingUserEvents;
  final CreateTableUseCase _createTable;
  final ResumePausedMatchUseCase _resumePausedMatch;
  final LeaveTableUseCase _leaveTable;
  final RespondInviteUseCase _respondInvite;
  final DisconnectGuestSessionUseCase _disconnectGuestSession;
  final OpenProjectLinkUseCase _openProjectLink;
  final AudioService _audioService;
  final LobbyAnalytics _lobbyAnalytics;
  final GameAnalytics _gameAnalytics;

  Future<void> _onStarted(MenuStarted event, Emitter<MenuState> emit) async {
    final fallbackName =
        _authRepository.currentProfile?.displayName ?? state.displayName;
    final isRegistered =
        _authRepository.currentProfile?.isRegistered ?? state.isRegistered;
    if (fallbackName != state.displayName ||
        isRegistered != state.isRegistered) {
      emit(
        state.copyWith(displayName: fallbackName, isRegistered: isRegistered),
      );
    }
    final versionRes = await _getAppVersion(const NoParams());
    final appVersion = versionRes.fold((_) => state.appVersion, (v) => v);

    final sessionRes = await _getCurrentSession(const NoParams());
    sessionRes.fold(
      (failure) => emit(
        state.copyWith(
          status: MenuStatus.ready,
          displayName: fallbackName,
          appVersion: appVersion,
          failure: failure,
        ),
      ),
      (session) => emit(
        reduceSessionLoaded(
          state,
          session: session,
          fallbackDisplayName: fallbackName,
          appVersion: appVersion,
        ),
      ),
    );

    await Future.wait<void>([
      emit.onEach<Either<Failure, MenuConnectionStatus>>(
        _watchConnectionStatus(const NoParams()),
        onData: (result) => result.fold(
          (_) {},
          (status) => emit(state.copyWith(connectionStatus: status)),
        ),
      ),
      emit.onEach<Either<Failure, MenuRealtimeEvent>>(
        _watchIncomingUserEvents(const NoParams()),
        onData: (result) => result.fold((_) {}, (realtimeEvent) {
          final reduced = reduceMenuRealtimeEvent(state, realtimeEvent);
          if (reduced.playInvitePing) {
            unawaited(_audioService.play(GameSfx.invitePing));
          }
          if (reduced.state != state) {
            emit(reduced.state);
          }
        }),
      ),
    ]);
  }

  Future<void> _onCreateTable(
    CreateTableRequested _,
    Emitter<MenuState> emit,
  ) async {
    if (!state.canCreateTable) return;
    emit(state.copyWith(status: MenuStatus.busy, failure: null));
    final result = await _createTable(const NoParams());
    if (result.isRight()) _lobbyAnalytics.tableCreated();
    result.fold(
      (failure) =>
          emit(state.copyWith(status: MenuStatus.ready, failure: failure)),
      (lobby) => emit(
        state.copyWith(
          status: MenuStatus.ready,
          activeTable: lobby,
          incomingInvite: null,
          navigateToTableId: lobby.tableId,
        ),
      ),
    );
  }

  void _onReturnToTable(ReturnToTableRequested _, Emitter<MenuState> emit) {
    final table = state.activeTable;
    if (table == null || !state.canReturnToTable) return;
    emit(state.copyWith(navigateToTableId: table.tableId));
  }

  Future<void> _onReconnectMatch(
    ReconnectMatchRequested _,
    Emitter<MenuState> emit,
  ) async {
    final activeMatch = state.activeMatch;
    if (activeMatch == null ||
        !activeMatch.canReconnect ||
        state.status == MenuStatus.busy) {
      return;
    }
    emit(state.copyWith(status: MenuStatus.busy, failure: null));
    final result = await _resumePausedMatch(
      ResumePausedMatchParams(matchId: activeMatch.matchId),
    );
    result.fold(
      (failure) => emit(reduceResumeMatchFailure(state, failure)),
      (tableId) => emit(
        state.copyWith(status: MenuStatus.ready, navigateToTableId: tableId),
      ),
    );
  }

  Future<void> _onLeavePausedMatch(
    LeavePausedMatchRequested _,
    Emitter<MenuState> emit,
  ) async {
    final tableId = state.activeTable?.tableId ?? state.activeMatch?.tableId;
    if (tableId == null || state.status == MenuStatus.busy) return;
    emit(state.copyWith(status: MenuStatus.busy, failure: null));
    final result = await _leaveTable(LeaveTableParams(tableId: tableId));
    if (result.isRight()) _reportLeftMatch();
    result.fold(
      (failure) =>
          emit(state.copyWith(status: MenuStatus.ready, failure: failure)),
      (_) => emit(
        state.copyWith(
          status: MenuStatus.ready,
          activeTable: null,
          activeMatch: null,
        ),
      ),
    );
  }

  Future<void> _onRespondInvite(
    RespondInviteRequested event,
    Emitter<MenuState> emit,
  ) async {
    if (state.status == MenuStatus.busy) return;
    emit(state.copyWith(status: MenuStatus.busy, failure: null));
    final result = await _respondInvite(
      RespondInviteParams(inviteId: event.inviteId, action: event.action),
    );
    result.fold((failure) => emit(reduceRespondInviteFailure(state, failure)), (
      response,
    ) {
      _lobbyAnalytics.inviteAnswered(event.action);
      if (event.action == InviteResponseAction.accept &&
          response.lobby != null) {
        _lobbyAnalytics.tableJoined();
      }
      emit(
        reduceRespondInviteSuccess(
          state,
          action: event.action,
          response: response,
        ),
      );
    });
  }

  /// Leaving from the menu ends a match that no `GameBloc` is watching.
  void _reportLeftMatch() {
    final match = state.activeMatch;
    if (match == null) return;
    final isHost =
        state.activeTable?.hostUserId == _authRepository.currentProfile?.userId;
    _gameAnalytics.matchAborted(
      matchId: match.matchId,
      reason: isHost ? MatchAbortReason.hostLeft : MatchAbortReason.playerLeft,
    );
  }

  void _onIncomingInviteExpired(
    IncomingInviteExpired event,
    Emitter<MenuState> emit,
  ) {
    if (state.incomingInvite?.inviteId != event.inviteId) return;
    emit(state.copyWith(incomingInvite: null, toastMessage: 'invite.expired'));
  }

  void _onOptionsModalToggled(
    OptionsModalToggled event,
    Emitter<MenuState> emit,
  ) => emit(state.copyWith(isOptionsOpen: event.isOpen));

  Future<void> _onExitApp(ExitAppRequested _, Emitter<MenuState> emit) async {
    if (state.status == MenuStatus.busy || state.status == MenuStatus.exited) {
      return;
    }
    emit(state.copyWith(status: MenuStatus.busy, failure: null));
    final tableId = state.activeTable?.tableId ?? state.activeMatch?.tableId;
    if (tableId != null) {
      final left = await _leaveTable(LeaveTableParams(tableId: tableId));
      if (left.isRight()) _reportLeftMatch();
    }
    // Exit keeps the persistent anonymous identity: only presence goes away.
    await _disconnectGuestSession(const NoParams());
    emit(
      state.copyWith(
        status: MenuStatus.exited,
        activeTable: null,
        activeMatch: null,
        incomingInvite: null,
        isOptionsOpen: false,
      ),
    );
  }

  // A failed launch is only logged by the repository: the menu stays usable
  // and there is nothing the player could do about it.
  Future<void> _onProjectLink(
    ProjectLinkRequested event,
    Emitter<MenuState> _,
  ) => _openProjectLink(OpenProjectLinkParams(link: event.link));

  void _onNavigationConsumed(
    MenuNavigationConsumed _,
    Emitter<MenuState> emit,
  ) => emit(state.copyWith(navigateToTableId: null));

  void _onToastConsumed(MenuToastConsumed _, Emitter<MenuState> emit) =>
      emit(state.copyWith(toastMessage: null, failure: null));
}
