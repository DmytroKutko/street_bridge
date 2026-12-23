import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/disconnect_guest_session_use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/lobby/analytics/lobby_analytics.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/usecases/create_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/respond_invite_use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';
import 'package:street_bridge/features/menu/domain/usecases/get_app_version_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/open_project_link_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/resume_paused_match_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_incoming_user_events_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_menu_connection_status_use_case.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';

import '../../../../helpers/recording_analytics_service.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockGetAppVersionUseCase extends Mock implements GetAppVersionUseCase;

class _MockGetCurrentSessionUseCase extends Mock
    implements GetCurrentSessionUseCase;

class _MockWatchMenuConnectionStatusUseCase extends Mock
    implements WatchMenuConnectionStatusUseCase;

class _MockWatchIncomingUserEventsUseCase extends Mock
    implements WatchIncomingUserEventsUseCase;

class _MockCreateTableUseCase extends Mock implements CreateTableUseCase;

class _MockResumePausedMatchUseCase extends Mock
    implements ResumePausedMatchUseCase;

class _MockLeaveTableUseCase extends Mock implements LeaveTableUseCase;

class _MockRespondInviteUseCase extends Mock implements RespondInviteUseCase;

class _MockDisconnectGuestSessionUseCase extends Mock
    implements DisconnectGuestSessionUseCase;

class _MockOpenProjectLinkUseCase extends Mock
    implements OpenProjectLinkUseCase;

class _MockAudioService extends Mock implements AudioService;

void main() {
  late RecordingAnalyticsService analytics;

  setUp(() => analytics = RecordingAnalyticsService());

  late _MockAuthRepository authRepository;
  late _MockGetAppVersionUseCase getAppVersion;
  late _MockGetCurrentSessionUseCase getCurrentSession;
  late _MockWatchMenuConnectionStatusUseCase watchConnectionStatus;
  late _MockWatchIncomingUserEventsUseCase watchIncomingUserEvents;
  late _MockCreateTableUseCase createTable;
  late _MockResumePausedMatchUseCase resumePausedMatch;
  late _MockLeaveTableUseCase leaveTable;
  late _MockRespondInviteUseCase respondInvite;
  late _MockDisconnectGuestSessionUseCase disconnectGuestSession;
  late _MockOpenProjectLinkUseCase openProjectLink;
  late _MockAudioService audioService;

  final nowUtc = DateTime.utc(2026, 12, 8, 18);
  final futureExpiry = DateTime.now().toUtc().add(const Duration(minutes: 5));

  final profile = GuestProfile(
    userId: 'uid-8401',
    guestCode: '8401',
    displayName: 'Guest_8401',
    createdAt: nowUtc,
  );

  final sampleLobby = TableLobby(
    tableId: 'tbl-100',
    hostUserId: 'uid-8401',
    status: TableStatus.waiting,
    maxPlayers: 4,
    players: [
      SeatedPlayer(
        seatIndex: 0,
        userId: 'uid-8401',
        displayName: 'Guest_8401',
        isHost: true,
        tableLosses: 0,
        isConnected: true,
        joinedAt: nowUtc,
      ),
    ],
    pendingInvites: const [],
    updatedAt: nowUtc,
  );

  final pausedMatch = ActiveMatchSummary(
    matchId: 'match-55',
    tableId: 'tbl-100',
    matchNumber: 1,
    status: 'paused',
    stateVersion: 7,
    canReconnect: true,
    pauseState: ActiveMatchPauseInfo(
      disconnectedUserIds: const ['uid-8401'],
      disconnectedDisplayNames: const ['Guest_8401'],
      pausedAt: nowUtc,
      pauseExpiresAt: futureExpiry,
      graceWindowSeconds: 15,
      timeoutSeconds: 120,
    ),
  );

  final incomingInvite = TableInvite(
    inviteId: 'inv-77',
    tableId: 'tbl-777',
    inviterUserId: 'uid-4192',
    inviterDisplayName: 'Guest_4192',
    inviteeUserId: 'uid-8401',
    inviteeDisplayName: 'Guest_8401',
    status: TableInviteStatus.pending,
    createdAt: nowUtc,
    expiresAt: futureExpiry,
  );

  const emptySession = CurrentSessionContext(
    profileUserId: 'uid-8401',
    profileGuestCode: '8401',
    profileDisplayName: 'Guest_8401',
    pendingInvites: [],
  );

  MenuBloc buildBloc() => MenuBloc(
    authRepository,
    getAppVersion,
    getCurrentSession,
    watchConnectionStatus,
    watchIncomingUserEvents,
    createTable,
    resumePausedMatch,
    leaveTable,
    respondInvite,
    disconnectGuestSession,
    openProjectLink,
    audioService,
    LobbyAnalytics(analytics),
    GameAnalytics(analytics),
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const ResumePausedMatchParams(matchId: 'fallback'));
    registerFallbackValue(const LeaveTableParams(tableId: 'fallback'));
    registerFallbackValue(
      const RespondInviteParams(
        inviteId: 'fallback',
        action: InviteResponseAction.accept,
      ),
    );
    registerFallbackValue(
      const OpenProjectLinkParams(link: ProjectLink.github),
    );
    registerFallbackValue(GameSfx.invitePing);
  });

  setUp(() {
    authRepository = _MockAuthRepository();
    getAppVersion = _MockGetAppVersionUseCase();
    getCurrentSession = _MockGetCurrentSessionUseCase();
    watchConnectionStatus = _MockWatchMenuConnectionStatusUseCase();
    watchIncomingUserEvents = _MockWatchIncomingUserEventsUseCase();
    createTable = _MockCreateTableUseCase();
    resumePausedMatch = _MockResumePausedMatchUseCase();
    leaveTable = _MockLeaveTableUseCase();
    respondInvite = _MockRespondInviteUseCase();
    disconnectGuestSession = _MockDisconnectGuestSessionUseCase();
    openProjectLink = _MockOpenProjectLinkUseCase();
    audioService = _MockAudioService();

    when(() => authRepository.currentProfile).thenReturn(profile);
    when(() => getAppVersion(any()))
        .thenAnswer((_) async => const Right('v1.0.0'));
    when(() => getCurrentSession(any()))
        .thenAnswer((_) async => const Right(emptySession));
    when(() => watchConnectionStatus(any())).thenAnswer(
      (_) => Stream<Either<Failure, MenuConnectionStatus>>.value(
        const Right(MenuConnectionStatus.online),
      ),
    );
    when(() => watchIncomingUserEvents(any())).thenAnswer(
      (_) => const Stream<Either<Failure, MenuRealtimeEvent>>.empty(),
    );
    when(() => audioService.play(any(), volume: any(named: 'volume')))
        .thenAnswer((_) async {});
  });

  group('MenuBloc', () {
    blocTest<MenuBloc, MenuState>(
      'should open a project link once on a double tap and stay silent when '
      'the launch fails',
      setUp: () => when(() => openProjectLink(any())).thenAnswer((_) async {
        await Future<void>.delayed(Duration.zero);
        return const Left(UnsupportedPlatformFailure());
      }),
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const ProjectLinkRequested(ProjectLink.youtube))
        ..add(const ProjectLinkRequested(ProjectLink.youtube)),
      wait: const Duration(milliseconds: 10),
      expect: () => const <MenuState>[],
      verify: (_) => verify(
        () => openProjectLink(
          const OpenProjectLinkParams(link: ProjectLink.youtube),
        ),
      ).called(1),
    );

    test('should load session, stream connection status, play invitePing on live invite, and cancel streams on close', () async {
      final connController =
          StreamController<Either<Failure, MenuConnectionStatus>>();
      final userEventsController =
          StreamController<Either<Failure, MenuRealtimeEvent>>();
      when(() => watchConnectionStatus(any()))
          .thenAnswer((_) => connController.stream);
      when(() => watchIncomingUserEvents(any()))
          .thenAnswer((_) => userEventsController.stream);

      final bloc = buildBloc();
      final states = <MenuState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const MenuStarted());
      await Future<void>.delayed(Duration.zero);

      connController.add(const Right(MenuConnectionStatus.online));
      userEventsController.add(Right(InviteReceivedMenuEvent(incomingInvite)));
      await Future<void>.delayed(Duration.zero);

      expect(states.last.status, MenuStatus.ready);
      expect(states.last.displayName, 'Guest_8401');
      expect(states.last.connectionStatus, MenuConnectionStatus.online);
      expect(states.last.incomingInvite, incomingInvite);
      verify(() => audioService.play(GameSfx.invitePing)).called(1);

      userEventsController.add(const Right(InviteCancelledMenuEvent('inv-77')));
      await Future<void>.delayed(Duration.zero);
      expect(states.last.incomingInvite, isNull);
      expect(states.last.toastMessage, 'invite.cancelled');

      await sub.cancel();
      await bloc.close();

      expect(connController.hasListener, isFalse);
      expect(userEventsController.hasListener, isFalse);

      await connController.close();
      await userEventsController.close();
    });

    test(
      'should show the guest nickname before the session request resolves',
      () async {
        final sessionCompleter =
            Completer<Either<Failure, CurrentSessionContext>>();
        when(() => getCurrentSession(any()))
            .thenAnswer((_) => sessionCompleter.future);

        final bloc = buildBloc();
        final states = <MenuState>[];
        final sub = bloc.stream.listen(states.add);

        bloc.add(const MenuStarted());
        await Future<void>.delayed(Duration.zero);

        expect(states.first.displayName, 'Guest_8401');
        expect(states.first.status, MenuStatus.initial);

        sessionCompleter.complete(const Right(emptySession));
        await sub.cancel();
        await bloc.close();
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should drop duplicate CreateTableRequested while in flight (droppable)',
      build: () {
        final completer = Completer<Either<Failure, TableLobby>>();
        when(() => createTable(any())).thenAnswer((_) {
          Future<void>.delayed(
            const Duration(milliseconds: 20),
            () => completer.complete(Right(sampleLobby)),
          );
          return completer.future;
        });
        return buildBloc();
      },
      seed: () => const MenuState(
        status: MenuStatus.ready,
        displayName: 'Guest_8401',
        connectionStatus: MenuConnectionStatus.online,
      ),
      act: (bloc) {
        bloc
          ..add(const CreateTableRequested())
          ..add(const CreateTableRequested());
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const MenuState(
          status: MenuStatus.busy,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
        ),
        MenuState(
          status: MenuStatus.ready,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby,
          navigateToTableId: 'tbl-100',
        ),
      ],
      verify: (_) {
        verify(() => createTable(any())).called(1);
        expect(analytics.names, ['table_created']);
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should navigate to lobby tableId when RespondInviteRequested accepts',
      build: () {
        when(() => respondInvite(any())).thenAnswer(
          (_) async => Right(
            RespondInviteResult(
              status: TableInviteStatus.accepted,
              lobby: sampleLobby.copyWith(tableId: 'tbl-777'),
            ),
          ),
        );
        return buildBloc();
      },
      seed: () => MenuState(
        status: MenuStatus.ready,
        displayName: 'Guest_8401',
        connectionStatus: MenuConnectionStatus.online,
        incomingInvite: incomingInvite,
      ),
      act: (bloc) => bloc.add(
        const RespondInviteRequested(
          inviteId: 'inv-77',
          action: InviteResponseAction.accept,
        ),
      ),
      expect: () => [
        MenuState(
          status: MenuStatus.busy,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          incomingInvite: incomingInvite,
        ),
        MenuState(
          status: MenuStatus.ready,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby.copyWith(tableId: 'tbl-777'),
          navigateToTableId: 'tbl-777',
        ),
      ],
      verify: (_) {
        expect(analytics.names, ['invite_answered', 'table_joined']);
        expect(analytics.events.first.parameters, {'answer': 'accepted'});
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should clear incomingInvite when RespondInviteRequested declines',
      build: () {
        when(() => respondInvite(any())).thenAnswer(
          (_) async => const Right(
            RespondInviteResult(status: TableInviteStatus.declined),
          ),
        );
        return buildBloc();
      },
      seed: () => MenuState(
        status: MenuStatus.ready,
        displayName: 'Guest_8401',
        connectionStatus: MenuConnectionStatus.online,
        incomingInvite: incomingInvite,
      ),
      act: (bloc) => bloc.add(
        const RespondInviteRequested(
          inviteId: 'inv-77',
          action: InviteResponseAction.decline,
        ),
      ),
      expect: () => [
        MenuState(
          status: MenuStatus.busy,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          incomingInvite: incomingInvite,
        ),
        const MenuState(
          status: MenuStatus.ready,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
        ),
      ],
      verify: (_) {
        expect(analytics.names, ['invite_answered']);
        expect(analytics.events.single.parameters, {'answer': 'declined'});
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should resume paused match and set navigateToTableId on ReconnectMatchRequested',
      build: () {
        when(
          () => resumePausedMatch(
            const ResumePausedMatchParams(matchId: 'match-55'),
          ),
        ).thenAnswer((_) async => const Right('tbl-100'));
        return buildBloc();
      },
      seed: () => MenuState(
        status: MenuStatus.ready,
        displayName: 'Guest_8401',
        connectionStatus: MenuConnectionStatus.online,
        activeTable: sampleLobby,
        activeMatch: pausedMatch,
      ),
      act: (bloc) => bloc.add(const ReconnectMatchRequested()),
      expect: () => [
        MenuState(
          status: MenuStatus.busy,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby,
          activeMatch: pausedMatch,
        ),
        MenuState(
          status: MenuStatus.ready,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby,
          activeMatch: pausedMatch,
          navigateToTableId: 'tbl-100',
        ),
      ],
      verify: (_) {
        verify(
          () => resumePausedMatch(
            const ResumePausedMatchParams(matchId: 'match-55'),
          ),
        ).called(1);
        expect(analytics.events, isEmpty);
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should leave paused match then only disconnect presence (identity kept) on ExitAppRequested',
      build: () {
        when(() => leaveTable(const LeaveTableParams(tableId: 'tbl-100')))
            .thenAnswer((_) async => const Right('aborted_to_lobby'));
        when(() => disconnectGuestSession(any()))
            .thenAnswer((_) async => const Right(unit));
        return buildBloc();
      },
      seed: () => MenuState(
        status: MenuStatus.ready,
        displayName: 'Guest_8401',
        connectionStatus: MenuConnectionStatus.online,
        activeTable: sampleLobby,
        activeMatch: pausedMatch,
      ),
      act: (bloc) => bloc.add(const ExitAppRequested()),
      expect: () => [
        MenuState(
          status: MenuStatus.busy,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby,
          activeMatch: pausedMatch,
        ),
        const MenuState(
          status: MenuStatus.exited,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
        ),
      ],
      verify: (_) {
        verifyInOrder([
          () => leaveTable(const LeaveTableParams(tableId: 'tbl-100')),
          () => disconnectGuestSession(any()),
        ]);
        expect(analytics.names, ['match_aborted']);
        expect(analytics.events.single.parameters, {'reason': 'host_left'});
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should navigate back to the open table when ReturnToTableRequested is dispatched',
      build: buildBloc,
      seed: () => MenuState(
        status: MenuStatus.ready,
        displayName: 'Guest_8401',
        connectionStatus: MenuConnectionStatus.online,
        activeTable: sampleLobby,
      ),
      act: (bloc) => bloc.add(const ReturnToTableRequested()),
      expect: () => [
        MenuState(
          status: MenuStatus.ready,
          displayName: 'Guest_8401',
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby,
          navigateToTableId: sampleLobby.tableId,
        ),
      ],
      verify: (_) {
        verifyNever(() => createTable(any()));
      },
    );

    blocTest<MenuBloc, MenuState>(
      'should ignore ReturnToTableRequested when not seated at any table',
      build: buildBloc,
      seed: () => const MenuState(
        status: MenuStatus.ready,
        connectionStatus: MenuConnectionStatus.online,
      ),
      act: (bloc) => bloc.add(const ReturnToTableRequested()),
      expect: () => const <MenuState>[],
    );
  });

  group('MenuState seated-table gating', () {
    test('disables Create Table and offers Return to Table while seated', () {
      final state = MenuState(
        status: MenuStatus.ready,
        connectionStatus: MenuConnectionStatus.online,
        activeTable: sampleLobby,
      );

      expect(state.hasOpenTable, isTrue);
      expect(state.canCreateTable, isFalse);
      expect(state.canReturnToTable, isTrue);
    });

    test(
      'prefers the Reconnect strip over Return to Table for a live match',
      () {
        final state = MenuState(
          status: MenuStatus.ready,
          connectionStatus: MenuConnectionStatus.online,
          activeTable: sampleLobby,
          activeMatch: pausedMatch,
        );

        expect(state.hasOpenTable, isFalse);
        expect(state.canReturnToTable, isFalse);
        expect(state.canCreateTable, isFalse);
      },
    );

    test('enables Create Table when not seated', () {
      const state = MenuState(
        status: MenuStatus.ready,
        connectionStatus: MenuConnectionStatus.online,
      );

      expect(state.canCreateTable, isTrue);
      expect(state.canReturnToTable, isFalse);
    });
  });
}
