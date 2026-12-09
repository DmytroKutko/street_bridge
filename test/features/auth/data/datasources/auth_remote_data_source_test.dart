import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_remote_data_source.dart';

class _MockAnonymousAuthService extends Mock implements AnonymousAuthService;

class _MockSupabaseEdgeClient extends Mock implements SupabaseEdgeClient;

class _MockRealtimeConnectionService extends Mock
    implements RealtimeConnectionService;

class _MockAudioService extends Mock implements AudioService;

void main() {
  late _MockAnonymousAuthService authService;
  late _MockSupabaseEdgeClient edgeClient;
  late _MockRealtimeConnectionService realtimeService;
  late _MockAudioService audioService;
  late AuthRemoteDataSourceImpl dataSource;

  setUp(() {
    authService = _MockAnonymousAuthService();
    edgeClient = _MockSupabaseEdgeClient();
    realtimeService = _MockRealtimeConnectionService();
    audioService = _MockAudioService();
    dataSource = AuthRemoteDataSourceImpl(
      authService,
      edgeClient,
      realtimeService,
      audioService,
    );
  });

  group('AuthRemoteDataSourceImpl', () {
    test('should sign in fresh, ensure profile, connect global Realtime, and preload SFX', () async {
      when(() => authService.signInFreshAnonymous()).thenAnswer(
        (_) async => const AnonymousSession(
          uid: 'uid-4821',
          displayName: '',
          isAnonymous: true,
          isPlatformSupported: true,
        ),
      );
      when(() => edgeClient.post('/profiles/ensure')).thenAnswer(
        (_) async => EdgeResponse(
          data: <String, dynamic>{
            'user_id': 'uid-4821',
            'guest_code': '4821',
            'display_name': 'Guest_4821',
            'created_at': '2026-12-08T18:00:00.000Z',
          },
          serverTime: DateTime.utc(2026, 12, 8, 18),
        ),
      );
      when(
        () => realtimeService.connectGlobalSession(
          userId: any(named: 'userId'),
          guestCode: any(named: 'guestCode'),
          displayName: any(named: 'displayName'),
        ),
      ).thenAnswer((_) async {});
      when(() => audioService.preloadAll()).thenAnswer((_) async {});

      final dto = await dataSource.ensureFreshGuestSession();

      expect(dto.userId, 'uid-4821');
      expect(dto.guestCode, '4821');
      expect(dto.displayName, 'Guest_4821');

      verifyInOrder([
        () => authService.signInFreshAnonymous(),
        () => edgeClient.post('/profiles/ensure'),
        () => realtimeService.connectGlobalSession(
          userId: 'uid-4821',
          guestCode: '4821',
          displayName: 'Guest_4821',
        ),
        () => audioService.preloadAll(),
      ]);
    });

    test('should throw AuthException with UNSUPPORTED_PLATFORM when platform is unsupported', () async {
      when(
        () => authService.signInFreshAnonymous(),
      ).thenAnswer((_) async => const AnonymousSession.unsupportedPlatform());

      await expectLater(
        dataSource.ensureFreshGuestSession,
        throwsA(
          isA<AuthException>().having(
            (error) => error.code,
            'code',
            AuthRemoteDataSourceImpl.unsupportedPlatformCode,
          ),
        ),
      );
      verifyNever(() => edgeClient.post(any()));
    });

    test(
      'should disconnect global Realtime before signing out anonymous user',
      () async {
        when(() => realtimeService.disconnectGlobalSession())
            .thenAnswer((_) async {});
        when(() => authService.signOut()).thenAnswer((_) async {});

        await dataSource.signOut();

        verifyInOrder([
          () => realtimeService.disconnectGlobalSession(),
          () => authService.signOut(),
        ]);
      },
    );
  });
}
