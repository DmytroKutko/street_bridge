import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/links/external_link_launcher.dart';
import 'package:street_bridge/core/network/connectivity_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/menu/data/repositories/menu_repository_impl.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockConnectivityService extends Mock implements ConnectivityService;

class _MockRealtimeConnectionService extends Mock
    implements RealtimeConnectionService;

class _MockSupabaseEdgeClient extends Mock implements SupabaseEdgeClient;

class _MockExternalLinkLauncher extends Mock implements ExternalLinkLauncher;

void main() {
  late _MockConnectivityService connectivityService;
  late _MockRealtimeConnectionService realtimeService;
  late _MockSupabaseEdgeClient edgeClient;
  late _MockExternalLinkLauncher linkLauncher;
  late Talker talker;
  late MenuRepositoryImpl repository;

  setUp(() {
    connectivityService = _MockConnectivityService();
    realtimeService = _MockRealtimeConnectionService();
    edgeClient = _MockSupabaseEdgeClient();
    linkLauncher = _MockExternalLinkLauncher();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    repository = MenuRepositoryImpl.withVersionLoader(
      connectivityService,
      realtimeService,
      edgeClient,
      linkLauncher,
      talker,
      () async => (version: '1.2.3', buildNumber: '15'),
    );
  });

  group('MenuRepositoryImpl.watchConnectionStatus', () {
    test('should combine OS connectivity and Realtime state into MenuConnectionStatus', () async {
      final osController = StreamController<bool>();
      final rtController = StreamController<bool>();
      when(() => connectivityService.watchOnline())
          .thenAnswer((_) => osController.stream);
      when(() => realtimeService.watchRealtimeConnected())
          .thenAnswer((_) => rtController.stream);

      final emitted = <MenuConnectionStatus>[];
      final sub = repository.watchConnectionStatus().listen(emitted.add);

      osController.add(true);
      rtController.add(false);
      await Future<void>.delayed(Duration.zero);

      rtController.add(true);
      await Future<void>.delayed(Duration.zero);

      // Duplicate state should be suppressed.
      rtController.add(true);
      await Future<void>.delayed(Duration.zero);

      osController.add(false);
      await Future<void>.delayed(Duration.zero);

      await sub.cancel();
      expect(osController.hasListener, isFalse);
      expect(rtController.hasListener, isFalse);
      expect(emitted, [
        MenuConnectionStatus.reconnecting,
        MenuConnectionStatus.online,
        MenuConnectionStatus.offline,
      ]);

      await osController.close();
      await rtController.close();
    });
  });

  group('MenuRepositoryImpl.watchIncomingUserEvents', () {
    test('should parse invite_received, invite_cancelled, player_kicked and skip malformed payloads', () async {
      final controller = StreamController<RealtimeEventMessage>();
      when(() => realtimeService.watchUserEvents())
          .thenAnswer((_) => controller.stream);

      final events = <MenuRealtimeEvent>[];
      final sub = repository.watchIncomingUserEvents().listen(events.add);

      controller
        ..add(
          const RealtimeEventMessage(
            event: 'invite_received',
            payload: <String, dynamic>{
              'invite': <String, dynamic>{
                'invite_id': 'inv-1',
                'table_id': 'tbl-1',
                'inviter_user_id': 'host-1',
                'inviter_display_name': 'Guest_4192',
                'invitee_user_id': 'guest-2',
                'invitee_display_name': 'Guest_8401',
                'status': 'pending',
                'created_at': '2026-12-08T18:00:00.000Z',
                'expires_at': '2026-12-08T18:05:00.000Z',
              },
            },
          ),
        )
        ..add(
          const RealtimeEventMessage(
            event: 'invite_received',
            payload: <String, dynamic>{'invite': 'invalid'},
          ),
        )
        ..add(
          const RealtimeEventMessage(
            event: 'invite_cancelled',
            payload: <String, dynamic>{'invite_id': 'inv-1'},
          ),
        )
        ..add(
          const RealtimeEventMessage(
            event: 'player_kicked',
            payload: <String, dynamic>{'table_id': 'tbl-1'},
          ),
        )
        ..add(
          const RealtimeEventMessage(
            event: 'unknown_event',
            payload: <String, dynamic>{},
          ),
        );

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      await controller.close();

      expect(events, hasLength(3));
      expect(
        events[0],
        InviteReceivedMenuEvent(
          TableInvite(
            inviteId: 'inv-1',
            tableId: 'tbl-1',
            inviterUserId: 'host-1',
            inviterDisplayName: 'Guest_4192',
            inviteeUserId: 'guest-2',
            inviteeDisplayName: 'Guest_8401',
            status: TableInviteStatus.pending,
            createdAt: DateTime.utc(2026, 12, 8, 18),
            expiresAt: DateTime.utc(2026, 12, 8, 18, 5),
          ),
        ),
      );
      expect(events[1], const InviteCancelledMenuEvent('inv-1'));
      expect(events[2], const PlayerKickedMenuEvent('tbl-1'));
    });
  });

  group('MenuRepositoryImpl.resumePausedMatch', () {
    test('should POST /game/matchId/resume, update availability to in_table, and return tableId', () async {
      when(() => edgeClient.post('/game/match-42/resume')).thenAnswer(
        (_) async => EdgeResponse(
          data: const <String, dynamic>{
            'resumed': true,
            'player_view': <String, dynamic>{'table_id': 'tbl-99'},
          },
          serverTime: DateTime.utc(2026, 12, 8, 18),
        ),
      );
      when(() => realtimeService.updateGlobalAvailability('in_table'))
          .thenAnswer((_) async {});

      final result = await repository.resumePausedMatch('match-42');

      expect(result, const Right<Failure, String>('tbl-99'));
      verify(() => edgeClient.post('/game/match-42/resume')).called(1);
      verify(() => realtimeService.updateGlobalAvailability('in_table'))
          .called(1);
    });

    test('should map ServerException into ServerFailure', () async {
      when(() => edgeClient.post('/game/match-42/resume')).thenThrow(
        const ServerException(
          'Match already ended',
          statusCode: 409,
          code: 'MATCH_NOT_PAUSED',
        ),
      );

      final result = await repository.resumePausedMatch('match-42');

      expect(
        result,
        const Left<Failure, String>(
          ServerFailure(
            'Match already ended',
            code: 'MATCH_NOT_PAUSED',
            statusCode: 409,
          ),
        ),
      );
      verifyNever(() => realtimeService.updateGlobalAvailability(any()));
    });
  });

  group('MenuRepositoryImpl.getAppVersion', () {
    test('should format loaded version with build number', () async {
      expect(await repository.getAppVersion(), 'v1.2.3 (15)');
    });

    test('should return v1.0.0 fallback when PackageInfo throws', () async {
      final failingRepo = MenuRepositoryImpl.withVersionLoader(
        connectivityService,
        realtimeService,
        edgeClient,
        linkLauncher,
        talker,
        () => Future<AppVersionInfo>.error(StateError('no plugin')),
      );

      expect(await failingRepo.getAppVersion(), 'v1.0.0');
    });

    test('should return v1.0.0 fallback when version is empty', () async {
      final emptyRepo = MenuRepositoryImpl.withVersionLoader(
        connectivityService,
        realtimeService,
        edgeClient,
        linkLauncher,
        talker,
        () async => (version: ' ', buildNumber: '7'),
      );

      expect(await emptyRepo.getAppVersion(), 'v1.0.0');
    });
  });

  group('formatAppVersionLabel', () {
    test('should prefix v and append build number', () {
      expect(formatAppVersionLabel('1.0.1', '15'), 'v1.0.1 (15)');
    });

    test('should keep an existing v prefix', () {
      expect(formatAppVersionLabel('v2.0.0', '3'), 'v2.0.0 (3)');
    });

    test('should omit empty build number', () {
      expect(formatAppVersionLabel(' 1.0.0 ', ''), 'v1.0.0');
    });

    test('should return null for an empty version', () {
      expect(formatAppVersionLabel('', '9'), isNull);
    });
  });

  group('MenuRepositoryImpl.openProjectLink', () {
    const expectedUrls = {
      ProjectLink.github: 'https://github.com/DmytroKutko/street_bridge',
      ProjectLink.youtube:
          'https://www.youtube.com/playlist?list=PLGDxsJl_AiSM',
    };

    for (final MapEntry(key: link, value: url) in expectedUrls.entries) {
      test('should open $url for ${link.name}', () async {
        when(() => linkLauncher.open(Uri.parse(url)))
            .thenAnswer((_) async => true);

        expect(
          await repository.openProjectLink(link),
          const Right<Failure, Unit>(unit),
        );
        verify(() => linkLauncher.open(Uri.parse(url))).called(1);
      });
    }

    test('should return a failure when nothing handles the link', () async {
      when(() => linkLauncher.open(ProjectLink.github.uri))
          .thenAnswer((_) async => false);

      final result = await repository.openProjectLink(ProjectLink.github);
      expect(result.isLeft(), isTrue);
    });

    test('should return a failure when the launch throws', () async {
      when(() => linkLauncher.open(ProjectLink.github.uri))
          .thenAnswer((_) async => throw StateError('no plugin'));

      final result = await repository.openProjectLink(ProjectLink.github);
      expect(result.isLeft(), isTrue);
    });
  });
}
