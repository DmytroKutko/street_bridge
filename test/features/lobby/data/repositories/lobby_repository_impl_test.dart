import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/lobby/data/datasources/lobby_remote_data_source.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/lobby/data/repositories/lobby_repository_impl.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockLobbyRemoteDataSource extends Mock implements LobbyRemoteDataSource;

void main() {
  late _MockLobbyRemoteDataSource remoteDataSource;
  late LobbyRepositoryImpl repository;

  setUp(() {
    remoteDataSource = _MockLobbyRemoteDataSource();
    repository = LobbyRepositoryImpl(
      remoteDataSource,
      Talker(settings: TalkerSettings(useConsoleLogs: false)),
    );
  });

  group('LobbyRepositoryImpl.searchPlayers availability & sorting', () {
    test(
      'should compute Online/Busy/Offline and sort Online -> Busy -> Offline',
      () async {
        when(() => remoteDataSource.searchPlayers('85')).thenAnswer(
          (_) async => const [
            PlayerSearchItemDto(
              userId: 'u_offline',
              guestCode: '8512',
              displayName: 'Guest_8512',
              inTable: false,
            ),
            PlayerSearchItemDto(
              userId: 'u_busy',
              guestCode: '8591',
              displayName: 'Guest_8591',
              inTable: true,
            ),
            PlayerSearchItemDto(
              userId: 'u_online',
              guestCode: '8537',
              displayName: 'Guest_8537',
              inTable: false,
            ),
            PlayerSearchItemDto(
              userId: 'u_stale_presence_in_table',
              guestCode: '8504',
              displayName: 'Guest_8504',
              inTable: false,
            ),
          ],
        );

        when(() => remoteDataSource.latestGlobalPresence)
            .thenReturn(const <String, GlobalPresenceEntry>{
              'u_busy': GlobalPresenceEntry(
                userId: 'u_busy',
                guestCode: '8591',
                displayName: 'Guest_8591',
                availability: 'online',
              ),
              'u_online': GlobalPresenceEntry(
                userId: 'u_online',
                guestCode: '8537',
                displayName: 'Guest_8537',
                availability: 'online',
              ),
              'u_stale_presence_in_table': GlobalPresenceEntry(
                userId: 'u_stale_presence_in_table',
                guestCode: '8504',
                displayName: 'Guest_8504',
                availability: 'in_table',
              ),
            });

        final result = await repository.searchPlayers(digits: 'Guest_85');

        expect(result.isRight(), isTrue);
        final players = result.getOrElse((_) => const []);
        expect(players.map((p) => p.userId).toList(), [
          'u_online',
          'u_busy',
          'u_offline',
          'u_stale_presence_in_table',
        ]);
        expect(players.map((p) => p.availability).toList(), [
          PlayerAvailability.online,
          PlayerAvailability.inTable,
          PlayerAvailability.offline,
          PlayerAvailability.offline,
        ]);
        verify(() => remoteDataSource.searchPlayers('85')).called(1);
      },
    );

    test('should map AppExceptions into typed Failure subclasses', () async {
      when(() => remoteDataSource.searchPlayers('4'))
          .thenThrow(const NetworkException('No network'));

      final networkRes = await repository.searchPlayers(digits: '4');
      expect(networkRes.isLeft(), isTrue);
      networkRes.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left'),
      );

      when(() => remoteDataSource.closeTable('t-1')).thenThrow(
        const ServerException('Forbidden', statusCode: 403, code: 'FORBIDDEN'),
      );
      final serverRes = await repository.closeTable('t-1');
      serverRes.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure.code, 'FORBIDDEN');
      }, (_) => fail('Expected Left'));
    });
  });

  group('LobbyRepositoryImpl presence side effects', () {
    test(
      'should leave table channel and restore online presence on closeTable',
      () async {
        when(() => remoteDataSource.closeTable('t-1')).thenAnswer((_) async {});
        when(() => remoteDataSource.leaveTableChannel())
            .thenAnswer((_) async {});
        when(() => remoteDataSource.updateGlobalAvailability('online'))
            .thenAnswer((_) async {});

        final result = await repository.closeTable('t-1');

        expect(result.isRight(), isTrue);
        verify(() => remoteDataSource.leaveTableChannel()).called(1);
        verify(() => remoteDataSource.updateGlobalAvailability('online'))
            .called(1);
      },
    );
  });

  group('LobbyRepositoryImpl.watchTableLobby self-removal cleanup', () {
    final waitingLobby = TableLobby(
      tableId: 't-1',
      hostUserId: 'host',
      status: TableStatus.waiting,
      maxPlayers: 4,
      players: const [],
      pendingInvites: const [],
      updatedAt: DateTime.utc(2026, 12, 12),
    );

    Future<void> drain(List<LobbyRealtimeEvent> events) async {
      when(
        () => remoteDataSource.joinTableChannel(
          tableId: 't-1',
          userId: 'me',
          displayName: 'Guest_0001',
          seatIndex: 1,
        ),
      ).thenAnswer((_) async {});
      when(() => remoteDataSource.watchTableLobbyEvents('t-1'))
          .thenAnswer((_) => Stream.fromIterable(events));
      when(() => remoteDataSource.leaveTableChannel()).thenAnswer((_) async {});
      when(() => remoteDataSource.updateGlobalAvailability('online'))
          .thenAnswer((_) async {});

      final emitted = await repository
          .watchTableLobby(
            tableId: 't-1',
            userId: 'me',
            displayName: 'Guest_0001',
            seatIndex: 1,
          )
          .toList();
      expect(emitted, hasLength(events.length));
    }

    test('table_closed leaves the table channel and restores online', () async {
      await drain(const [
        TableClosedEvent(tableId: 't-1', reason: 'host_left'),
      ]);

      verify(() => remoteDataSource.leaveTableChannel()).called(1);
      verify(() => remoteDataSource.updateGlobalAvailability('online'))
          .called(1);
    });

    test('being kicked or removed by an abort restores online', () async {
      await drain([
        const PlayerKickedEvent(
          tableId: 't-1',
          kickedUserId: 'me',
          displayName: 'Guest_0001',
        ),
        LobbyMatchAbortedEvent(
          removedUserIds: const ['me'],
          lobby: waitingLobby,
        ),
      ]);

      verify(() => remoteDataSource.leaveTableChannel()).called(2);
    });

    test('events about other players keep us seated', () async {
      await drain([
        const PlayerKickedEvent(
          tableId: 't-1',
          kickedUserId: 'someone-else',
          displayName: 'Guest_0002',
        ),
        LobbyMatchAbortedEvent(
          removedUserIds: const ['someone-else'],
          lobby: waitingLobby,
        ),
      ]);

      verifyNever(() => remoteDataSource.leaveTableChannel());
      verifyNever(() => remoteDataSource.updateGlobalAvailability('online'));
    });
  });

  group('LobbyRepositoryImpl seat reconciliation', () {
    CurrentSessionContextDto sessionWithoutTable() =>
        CurrentSessionContextDto.fromJson(const <String, dynamic>{
          'profile': <String, dynamic>{
            'user_id': 'me',
            'guest_code': '0001',
            'display_name': 'Guest_0001',
            'created_at': '2026-12-12T10:00:00.000Z',
          },
          'active_table': null,
          'active_match': null,
          'pending_invites': <Map<String, dynamic>>[],
        });

    setUp(() {
      when(() => remoteDataSource.leaveTableChannel()).thenAnswer((_) async {});
      when(() => remoteDataSource.updateGlobalAvailability('online'))
          .thenAnswer((_) async {});
    });

    test(
      'loading a session with no seat drops channels and restores online',
      () async {
        when(() => remoteDataSource.getCurrentSession())
            .thenAnswer((_) async => sessionWithoutTable());

        final result = await repository.getCurrentSession();

        expect(result.getRight().toNullable()?.activeTable, isNull);
        verify(() => remoteDataSource.leaveTableChannel()).called(1);
        verify(() => remoteDataSource.updateGlobalAvailability('online'))
            .called(1);
      },
    );

    test(
      'leave after being removed (FORBIDDEN) still completes locally',
      () async {
        when(() => remoteDataSource.leaveTable('t-1')).thenThrow(
          const AuthException(
            'Only active seated players can leave this table.',
            code: 'FORBIDDEN',
          ),
        );

        final result = await repository.leaveTable('t-1');

        expect(result.getRight().toNullable(), 'left_lobby');
        verify(() => remoteDataSource.leaveTableChannel()).called(1);
      },
    );

    test('other leave errors are still reported', () async {
      when(() => remoteDataSource.leaveTable('t-1'))
          .thenThrow(const NetworkException('offline'));

      final result = await repository.leaveTable('t-1');

      expect(result.getLeft().toNullable(), isA<NetworkFailure>());
      verifyNever(() => remoteDataSource.leaveTableChannel());
    });
  });
}
