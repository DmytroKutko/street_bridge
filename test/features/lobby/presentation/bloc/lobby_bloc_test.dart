import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/usecases/cancel_invite_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/close_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/invite_player_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/kick_player_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/search_players_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/start_match_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/watch_table_lobby_use_case.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';

class _MockGetCurrentSessionUseCase extends Mock
    implements GetCurrentSessionUseCase;

class _MockWatchTableLobbyUseCase extends Mock
    implements WatchTableLobbyUseCase;

class _MockSearchPlayersUseCase extends Mock implements SearchPlayersUseCase;

class _MockInvitePlayerUseCase extends Mock implements InvitePlayerUseCase;

class _MockCancelInviteUseCase extends Mock implements CancelInviteUseCase;

class _MockKickPlayerUseCase extends Mock implements KickPlayerUseCase;

class _MockStartMatchUseCase extends Mock implements StartMatchUseCase;

class _MockLeaveTableUseCase extends Mock implements LeaveTableUseCase;

class _MockCloseTableUseCase extends Mock implements CloseTableUseCase;

class _MockAudioService extends Mock implements AudioService;

void main() {
  late _MockGetCurrentSessionUseCase getCurrentSession;
  late _MockWatchTableLobbyUseCase watchTableLobby;
  late _MockSearchPlayersUseCase searchPlayers;
  late _MockInvitePlayerUseCase invitePlayer;
  late _MockCancelInviteUseCase cancelInvite;
  late _MockKickPlayerUseCase kickPlayer;
  late _MockStartMatchUseCase startMatch;
  late _MockLeaveTableUseCase leaveTable;
  late _MockCloseTableUseCase closeTable;
  late _MockAudioService audioService;

  final now = DateTime.utc(2026, 12, 8, 18);
  final hostSeat = SeatedPlayer(
    seatIndex: 0,
    userId: 'host-1',
    displayName: 'Guest_8401',
    isHost: true,
    tableLosses: 0,
    isConnected: true,
    joinedAt: now,
  );
  final guestSeat = SeatedPlayer(
    seatIndex: 1,
    userId: 'guest-2',
    displayName: 'Guest_4192',
    isHost: false,
    tableLosses: 0,
    isConnected: true,
    joinedAt: now,
  );
  final singleHostLobby = TableLobby(
    tableId: 'table-1',
    hostUserId: 'host-1',
    status: TableStatus.waiting,
    maxPlayers: 4,
    players: [hostSeat],
    pendingInvites: const [],
    updatedAt: now,
  );
  final twoPlayerLobby = singleHostLobby.copyWith(
    players: [hostSeat, guestSeat],
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const WatchTableLobbyParams(tableId: 't'));
    registerFallbackValue(const SearchPlayersParams(digits: ''));
    registerFallbackValue(
      const InvitePlayerParams(tableId: 't', inviteeUserId: 'u'),
    );
    registerFallbackValue(
      const CancelInviteParams(tableId: 't', inviteId: 'i'),
    );
    registerFallbackValue(
      const KickPlayerParams(tableId: 't', targetUserId: 'u'),
    );
    registerFallbackValue(const StartMatchParams(tableId: 't'));
    registerFallbackValue(const LeaveTableParams(tableId: 't'));
    registerFallbackValue(const CloseTableParams(tableId: 't'));
    registerFallbackValue(GameSfx.invitePing);
  });

  setUp(() {
    getCurrentSession = _MockGetCurrentSessionUseCase();
    watchTableLobby = _MockWatchTableLobbyUseCase();
    searchPlayers = _MockSearchPlayersUseCase();
    invitePlayer = _MockInvitePlayerUseCase();
    cancelInvite = _MockCancelInviteUseCase();
    kickPlayer = _MockKickPlayerUseCase();
    startMatch = _MockStartMatchUseCase();
    leaveTable = _MockLeaveTableUseCase();
    closeTable = _MockCloseTableUseCase();
    audioService = _MockAudioService();

    when(() => audioService.play(any())).thenAnswer((_) async {});
  });

  LobbyBloc buildBloc({Duration debounce = const Duration(milliseconds: 25)}) =>
      LobbyBloc.withDebounce(
        getCurrentSession,
        watchTableLobby,
        searchPlayers,
        invitePlayer,
        cancelInvite,
        kickPlayer,
        startMatch,
        leaveTable,
        closeTable,
        audioService,
        searchDebounce: debounce,
      );

  group('LobbyBloc Realtime subscription & audio', () {
    late StreamController<Either<Failure, LobbyRealtimeEvent>> streamController;

    setUp(() {
      streamController =
          StreamController<Either<Failure, LobbyRealtimeEvent>>();
      when(() => getCurrentSession(any())).thenAnswer(
        (_) async => Right<Failure, CurrentSessionContext>(
          CurrentSessionContext(
            profileUserId: 'host-1',
            profileGuestCode: '8401',
            profileDisplayName: 'Guest_8401',
            activeTable: singleHostLobby,
            pendingInvites: const [],
          ),
        ),
      );
      when(() => watchTableLobby(any()))
          .thenAnswer((_) => streamController.stream);
    });

    tearDown(() async {
      await streamController.close();
    });

    blocTest<LobbyBloc, LobbyState>(
      'should load session, stream updates, play invitePing on join, and clean up stream',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const LobbySubscribed(tableId: 'table-1'));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        streamController.add(Right(LobbyUpdatedEvent(lobby: twoPlayerLobby)));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      expect: () => [
        const LobbyState(status: LobbyStatus.loading),
        LobbyState(
          status: LobbyStatus.ready,
          lobby: singleHostLobby,
          currentUserId: 'host-1',
        ),
        LobbyState(
          status: LobbyStatus.ready,
          lobby: twoPlayerLobby,
          currentUserId: 'host-1',
        ),
      ],
      verify: (_) {
        verify(() => audioService.play(GameSfx.invitePing)).called(1);
        expect(streamController.hasListener, isFalse);
      },
    );
  });

  group('LobbyBloc restartable() debounced search', () {
    const result85 = [
      PlayerSearchResult(
        userId: 'u-85',
        guestCode: '8537',
        displayName: 'Guest_8537',
        availability: PlayerAvailability.online,
      ),
    ];

    blocTest<LobbyBloc, LobbyState>(
      'should debounce rapid keystrokes and only query latest digits',
      build: () {
        when(() => searchPlayers(const SearchPlayersParams(digits: '85')))
            .thenAnswer((_) async => const Right(result85));
        return buildBloc(debounce: const Duration(milliseconds: 30));
      },
      act: (bloc) async {
        bloc
          ..add(const SearchDigitsChanged('8'))
          ..add(const SearchDigitsChanged('85'));
        await Future<void>.delayed(const Duration(milliseconds: 60));
      },
      expect: () => [
        const LobbyState(searchDigits: '85', isSearching: true),
        const LobbyState(searchDigits: '85', searchResults: result85),
      ],
      verify: (_) {
        verifyNever(
          () => searchPlayers(const SearchPlayersParams(digits: '8')),
        );
        verify(() => searchPlayers(const SearchPlayersParams(digits: '85')))
            .called(1);
      },
    );

    blocTest<LobbyBloc, LobbyState>(
      'should cancel stale in-flight search via restartable() when newer query arrives',
      build: () {
        final slowCompleter =
            Completer<Either<Failure, List<PlayerSearchResult>>>();
        when(() => searchPlayers(const SearchPlayersParams(digits: '4')))
            .thenAnswer((_) => slowCompleter.future);
        when(() => searchPlayers(const SearchPlayersParams(digits: '48')))
            .thenAnswer((_) async {
              slowCompleter.complete(const Right([]));
              return const Right(result85);
            });
        return buildBloc(debounce: Duration.zero);
      },
      act: (bloc) async {
        bloc.add(const SearchDigitsChanged('4'));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        bloc.add(const SearchDigitsChanged('48'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      expect: () => [
        const LobbyState(searchDigits: '4', isSearching: true),
        const LobbyState(searchDigits: '48', isSearching: true),
        const LobbyState(searchDigits: '48', searchResults: result85),
      ],
    );

    blocTest<LobbyBloc, LobbyState>(
      'should load initial online players immediately when picker opens',
      build: () {
        when(() => searchPlayers(const SearchPlayersParams(digits: '')))
            .thenAnswer((_) async => const Right(result85));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const PickerToggled(isOpen: true)),
      expect: () => [
        const LobbyState(isPickerOpen: true, isSearching: true),
        const LobbyState(isPickerOpen: true, searchResults: result85),
      ],
    );
  });

  group('LobbyBloc droppable() guards', () {
    blocTest<LobbyBloc, LobbyState>(
      'should drop duplicate rapid InvitePlayerRequested events',
      build: () {
        when(() => invitePlayer(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return Right(singleHostLobby);
        });
        return buildBloc();
      },
      seed: () => LobbyState(
        status: LobbyStatus.ready,
        lobby: singleHostLobby,
        currentUserId: 'host-1',
        isPickerOpen: true,
      ),
      act: (bloc) async {
        bloc
          ..add(const InvitePlayerRequested('guest-2'))
          ..add(const InvitePlayerRequested('guest-2'));
        await Future<void>.delayed(const Duration(milliseconds: 60));
      },
      verify: (_) {
        verify(() => invitePlayer(any())).called(1);
      },
    );

    blocTest<LobbyBloc, LobbyState>(
      'should ignore StartMatchRequested when fewer than 2 players are seated',
      build: buildBloc,
      seed: () => LobbyState(
        status: LobbyStatus.ready,
        lobby: singleHostLobby,
        currentUserId: 'host-1',
      ),
      act: (bloc) => bloc.add(const StartMatchRequested()),
      expect: () => const <LobbyState>[],
      verify: (_) {
        verifyNever(() => startMatch(any()));
      },
    );

    blocTest<LobbyBloc, LobbyState>(
      'should drop duplicate rapid StartMatchRequested events when >= 2 players seated',
      build: () {
        when(() => startMatch(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return Right(
            StartMatchResult(lobby: twoPlayerLobby, matchId: 'match-99'),
          );
        });
        return buildBloc();
      },
      seed: () => LobbyState(
        status: LobbyStatus.ready,
        lobby: twoPlayerLobby,
        currentUserId: 'host-1',
      ),
      act: (bloc) async {
        bloc
          ..add(const StartMatchRequested())
          ..add(const StartMatchRequested());
        await Future<void>.delayed(const Duration(milliseconds: 60));
      },
      expect: () => [
        LobbyState(
          status: LobbyStatus.ready,
          lobby: twoPlayerLobby,
          currentUserId: 'host-1',
          isSubmittingAction: true,
        ),
        LobbyState(
          status: LobbyStatus.starting,
          lobby: twoPlayerLobby,
          currentUserId: 'host-1',
          startedMatchId: 'match-99',
        ),
      ],
      verify: (_) {
        verify(() => startMatch(any())).called(1);
      },
    );
  });
}
