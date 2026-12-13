import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/lobby/data/datasources/lobby_event_parser.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

void main() {
  final sampleLobbyJson = <String, dynamic>{
    'table_id': 'table-uuid-1',
    'host_user_id': 'host-uid',
    'status': 'waiting',
    'max_players': 4,
    'players': <Map<String, dynamic>>[
      <String, dynamic>{
        'seat_index': 0,
        'user_id': 'host-uid',
        'display_name': 'Guest_8401',
        'is_host': true,
        'table_losses': 1,
        'is_connected': true,
        'joined_at': '2026-12-08T18:00:00.000Z',
        'is_bot': false,
      },
      <String, dynamic>{
        'seat_index': 1,
        'user_id': 'guest-uid',
        'display_name': 'Guest_4192',
        'is_host': false,
        'table_losses': 0,
        'is_connected': true,
        'joined_at': '2026-12-08T18:01:00.000Z',
        'is_bot': false,
      },
    ],
    'pending_invites': <Map<String, dynamic>>[
      <String, dynamic>{
        'invite_id': 'inv-1',
        'table_id': 'table-uuid-1',
        'inviter_user_id': 'host-uid',
        'inviter_display_name': 'Guest_8401',
        'invitee_user_id': 'guest-2',
        'invitee_display_name': 'Guest_7304',
        'status': 'pending',
        'created_at': '2026-12-08T18:02:00.000Z',
        'expires_at': '2026-12-08T18:07:00.000Z',
      },
    ],
    'active_match_id': null,
    'updated_at': '2026-12-08T18:02:00.000Z',
  };

  group('Lobby DTO snake_case mapping', () {
    test(
      'should round-trip TableLobbyDto between snake_case JSON and entity',
      () {
        final dto = TableLobbyDto.fromJson(sampleLobbyJson);
        final entity = dto.toEntity();

        expect(entity.tableId, 'table-uuid-1');
        expect(entity.hostUserId, 'host-uid');
        expect(entity.status, TableStatus.waiting);
        expect(entity.maxPlayers, 4);
        expect(entity.players, hasLength(2));
        expect(entity.players.first.seatIndex, 0);
        expect(entity.players.first.tableLosses, 1);
        expect(entity.pendingInvites.single.status, TableInviteStatus.pending);
        expect(entity.nextAddPlayerSlotIndex, 3);

        final reserialized = TableLobbyDto.fromEntity(entity).toJson();
        expect(reserialized, equals(sampleLobbyJson));
      },
    );

    test('should map CurrentSessionContextDto with paused active_match', () {
      final json = <String, dynamic>{
        'profile': <String, dynamic>{
          'user_id': 'host-uid',
          'guest_code': '8401',
          'display_name': 'Guest_8401',
          'created_at': '2026-12-08T17:55:00.000Z',
        },
        'active_table': sampleLobbyJson,
        'active_match': <String, dynamic>{
          'match_id': 'match-uuid-9',
          'table_id': 'table-uuid-1',
          'match_number': 2,
          'status': 'paused',
          'state_version': 7,
          'pause_state': <String, dynamic>{
            'disconnected_user_ids': <String>['guest-uid'],
            'disconnected_display_names': <String>['Guest_4192'],
            'paused_at': '2026-12-08T18:10:00.000Z',
            'pause_expires_at': '2026-12-08T18:12:00.000Z',
            'grace_window_seconds': 15,
            'timeout_seconds': 120,
          },
          'can_reconnect': true,
        },
        'pending_invites': <Map<String, dynamic>>[],
      };

      final context = CurrentSessionContextDto.fromJson(json).toEntity();

      expect(context.profileUserId, 'host-uid');
      expect(context.profileGuestCode, '8401');
      expect(context.profileDisplayName, 'Guest_8401');
      expect(context.activeTable?.tableId, 'table-uuid-1');
      expect(context.hasReconnectableMatch, isTrue);
      expect(context.activeMatch?.matchNumber, 2);
      expect(context.activeMatch?.pauseState?.disconnectedUserIds, [
        'guest-uid',
      ]);
      expect(context.activeMatch?.pauseState?.timeoutSeconds, 120);
    });

    test('should parse PlayerSearchItemDto and StartMatchResponseDto', () {
      final searchDto = PlayerSearchItemDto.fromJson(const <String, dynamic>{
        'user_id': 'u-5',
        'guest_code': '8537',
        'display_name': 'Guest_8537',
        'in_table': false,
      });
      expect(searchDto.userId, 'u-5');
      expect(searchDto.guestCode, '8537');
      expect(searchDto.inTable, isFalse);

      final startDto = StartMatchResponseDto.fromJson(<String, dynamic>{
        'lobby': sampleLobbyJson,
        'player_view': const <String, dynamic>{
          'match_id': 'match-42',
          'hand_channel_topic': 'hand:match-42:secret-xyz',
        },
      });
      final started = startDto.toEntity();
      expect(started.matchId, 'match-42');
      expect(started.handChannelTopic, 'hand:match-42:secret-xyz');
      expect(started.lobby.tableId, 'table-uuid-1');
    });
  });

  group('parseLobbyRealtimeMessage', () {
    test(
      'should map all 6 lobby Realtime events and ignore foreign tables',
      () {
        final updated = parseLobbyRealtimeMessage(
          tableId: 'table-uuid-1',
          message: RealtimeEventMessage(
            event: 'table_updated',
            payload: <String, dynamic>{'lobby': sampleLobbyJson},
          ),
        );
        expect(updated, isA<LobbyUpdatedEvent>());

        final closed = parseLobbyRealtimeMessage(
          tableId: 'table-uuid-1',
          message: const RealtimeEventMessage(
            event: 'table_closed',
            payload: <String, dynamic>{
              'table_id': 'table-uuid-1',
              'reason': 'host_closed',
            },
          ),
        );
        expect(
          closed,
          const TableClosedEvent(
            tableId: 'table-uuid-1',
            reason: 'host_closed',
          ),
        );

        final kicked = parseLobbyRealtimeMessage(
          tableId: 'table-uuid-1',
          message: const RealtimeEventMessage(
            event: 'player_kicked',
            payload: <String, dynamic>{
              'table_id': 'table-uuid-1',
              'user_id': 'guest-uid',
              'display_name': 'Guest_4192',
            },
          ),
        );
        expect(
          kicked,
          const PlayerKickedEvent(
            tableId: 'table-uuid-1',
            kickedUserId: 'guest-uid',
            displayName: 'Guest_4192',
          ),
        );

        final started = parseLobbyRealtimeMessage(
          tableId: 'table-uuid-1',
          message: const RealtimeEventMessage(
            event: 'match_started',
            payload: <String, dynamic>{
              'table_id': 'table-uuid-1',
              'match_id': 'match-1',
              'match_number': 1,
              'state_version': 1,
            },
          ),
        );
        expect(
          started,
          const MatchStartedEvent(
            tableId: 'table-uuid-1',
            matchId: 'match-1',
            matchNumber: 1,
            stateVersion: 1,
          ),
        );

        final declined = parseLobbyRealtimeMessage(
          tableId: 'table-uuid-1',
          message: const RealtimeEventMessage(
            event: 'invite_declined',
            payload: <String, dynamic>{
              'table_id': 'table-uuid-1',
              'invitee_display_name': 'Guest_7304',
            },
          ),
        );
        expect(
          declined,
          const InviteDeclinedEvent(inviteeDisplayName: 'Guest_7304'),
        );

        final aborted = parseLobbyRealtimeMessage(
          tableId: 'table-uuid-1',
          message: RealtimeEventMessage(
            event: 'match_aborted',
            payload: <String, dynamic>{
              'table_id': 'table-uuid-1',
              'removed_user_ids': const <String>['guest-uid'],
              'lobby': sampleLobbyJson,
            },
          ),
        );
        expect(aborted, isA<LobbyMatchAbortedEvent>());

        final foreign = parseLobbyRealtimeMessage(
          tableId: 'other-table',
          message: RealtimeEventMessage(
            event: 'table_updated',
            payload: <String, dynamic>{'lobby': sampleLobbyJson},
          ),
        );
        expect(foreign, isNull);
      },
    );
  });
}
