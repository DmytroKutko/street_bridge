import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth;

class _MockUserCredential extends Mock implements UserCredential;

class _MockUser extends Mock implements User;

void main() {
  group('FirebaseAnonymousAuthService.ensureSignedIn', () {
    late _MockFirebaseAuth firebaseAuth;
    late _MockUser storedUser;
    late _MockUser freshUser;
    late _MockUserCredential credential;
    late FirebaseAnonymousAuthService service;

    setUp(() {
      firebaseAuth = _MockFirebaseAuth();
      storedUser = _MockUser();
      freshUser = _MockUser();
      credential = _MockUserCredential();
      service = FirebaseAnonymousAuthService(
        firebaseAuth: firebaseAuth,
        restoreTimeout: const Duration(milliseconds: 20),
      );

      when(() => storedUser.uid).thenReturn('stored-uid');
      when(() => storedUser.isAnonymous).thenReturn(true);
      when(() => freshUser.uid).thenReturn('fresh-uid');
      when(() => freshUser.isAnonymous).thenReturn(true);
      when(() => credential.user).thenReturn(freshUser);
      when(() => firebaseAuth.signInAnonymously())
          .thenAnswer((_) async => credential);
      when(() => firebaseAuth.signOut()).thenAnswer((_) async {});
    });

    test('reuses the persisted user after validating its token', () async {
      when(() => firebaseAuth.currentUser).thenReturn(storedUser);
      when(() => storedUser.getIdToken(true)).thenAnswer((_) async => 'jwt');

      final session = await service.ensureSignedIn();

      expect(session.uid, 'stored-uid');
      expect(session.isAnonymous, isTrue);
      expect(session.isSignedIn, isTrue);
      verifyNever(() => firebaseAuth.signInAnonymously());
      verifyNever(() => firebaseAuth.signOut());
    });

    test(
      'waits for async persistence restore (Web) before deciding to sign in',
      () async {
        when(() => firebaseAuth.currentUser).thenReturn(null);
        when(() => firebaseAuth.authStateChanges())
            .thenAnswer((_) => Stream<User?>.value(storedUser));
        when(() => storedUser.getIdToken(true)).thenAnswer((_) async => 'jwt');

        final session = await service.ensureSignedIn();

        expect(session.uid, 'stored-uid');
        verifyNever(() => firebaseAuth.signInAnonymously());
      },
    );

    test('signs in anonymously once when no user is persisted', () async {
      when(() => firebaseAuth.currentUser).thenReturn(null);
      when(() => firebaseAuth.authStateChanges())
          .thenAnswer((_) => Stream<User?>.value(null));

      final session = await service.ensureSignedIn();

      expect(session.uid, 'fresh-uid');
      verify(() => firebaseAuth.signInAnonymously()).called(1);
      verifyNever(() => firebaseAuth.signOut());
    });

    test(
      'falls back to signing in when persistence restore times out',
      () async {
        when(() => firebaseAuth.currentUser).thenReturn(null);
        when(() => firebaseAuth.authStateChanges())
            .thenAnswer((_) => const Stream<User?>.empty().asBroadcastStream());

        final session = await service.ensureSignedIn();

        expect(session.uid, 'fresh-uid');
        verify(() => firebaseAuth.signInAnonymously()).called(1);
      },
    );

    for (final code in [
      'user-not-found',
      'user-disabled',
      'invalid-user-token',
    ]) {
      test(
        'replaces the persisted user once when token refresh fails with $code',
        () async {
          when(() => firebaseAuth.currentUser).thenReturn(storedUser);
          when(() => storedUser.getIdToken(true))
              .thenThrow(FirebaseAuthException(code: code));

          final session = await service.ensureSignedIn();

          expect(session.uid, 'fresh-uid');
          verifyInOrder([
            () => firebaseAuth.signOut(),
            () => firebaseAuth.signInAnonymously(),
          ]);
        },
      );
    }

    test(
      'keeps the persisted identity and rethrows on network errors',
      () async {
        when(() => firebaseAuth.currentUser).thenReturn(storedUser);
        when(() => storedUser.getIdToken(true))
            .thenThrow(FirebaseAuthException(code: 'network-request-failed'));

        await expectLater(
          service.ensureSignedIn(),
          throwsA(
            isA<FirebaseAuthException>().having(
              (error) => error.code,
              'code',
              'network-request-failed',
            ),
          ),
        );
        verifyNever(() => firebaseAuth.signOut());
        verifyNever(() => firebaseAuth.signInAnonymously());
      },
    );

    test('throws StateError when anonymous sign-in yields no user', () async {
      when(() => firebaseAuth.currentUser).thenReturn(null);
      when(() => firebaseAuth.authStateChanges())
          .thenAnswer((_) => Stream<User?>.value(null));
      when(() => credential.user).thenReturn(null);

      await expectLater(service.ensureSignedIn(), throwsStateError);
    });
  });

  group('FirebaseAnonymousAuthService.getIdToken', () {
    test('returns the current user token or null when signed out', () async {
      final firebaseAuth = _MockFirebaseAuth();
      final user = _MockUser();
      final service = FirebaseAnonymousAuthService(firebaseAuth: firebaseAuth);

      when(() => firebaseAuth.currentUser).thenReturn(user);
      when(user.getIdToken).thenAnswer((_) async => 'jwt-token');
      expect(await service.getIdToken(), 'jwt-token');

      when(() => firebaseAuth.currentUser).thenReturn(null);
      expect(await service.getIdToken(), isNull);
    });
  });

  group('UnsupportedPlatformAuthService', () {
    test('returns unsupported session and null token', () async {
      const service = UnsupportedPlatformAuthService();
      final session = await service.ensureSignedIn();

      expect(session.isPlatformSupported, isFalse);
      expect(session.isSignedIn, isFalse);
      expect(service.currentUid, isNull);
      expect(await service.getIdToken(), isNull);
    });
  });
}
