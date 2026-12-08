import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth;

class _MockUserCredential extends Mock implements UserCredential;

class _MockUser extends Mock implements User;

void main() {
  group('generateGuestDisplayName', () {
    test('produces Guest_XXXX with 4 digits', () {
      final name = generateGuestDisplayName(Random(42));
      expect(name, matches(RegExp(r'^Guest_\d{4}$')));
    });
  });

  group('FirebaseAnonymousAuthService', () {
    late _MockFirebaseAuth firebaseAuth;
    late _MockUser user;
    late _MockUserCredential credential;

    setUp(() {
      firebaseAuth = _MockFirebaseAuth();
      user = _MockUser();
      credential = _MockUserCredential();
    });

    test(
      'signs in anonymously and assigns Guest_XXXX when no user exists',
      () async {
        when(() => firebaseAuth.currentUser).thenReturn(null);
        when(() => firebaseAuth.signInAnonymously())
            .thenAnswer((_) async => credential);
        when(() => credential.user).thenReturn(user);
        when(() => user.uid).thenReturn('firebase-uid-123');
        when(() => user.displayName).thenReturn(null);
        when(() => user.isAnonymous).thenReturn(true);
        when(() => user.updateDisplayName(any())).thenAnswer((_) async {});

        final service = FirebaseAnonymousAuthService(
          firebaseAuth: firebaseAuth,
          random: Random(7),
        );
        final session = await service.ensureSignedIn();

        expect(session.uid, 'firebase-uid-123');
        expect(session.displayName, matches(RegExp(r'^Guest_\d{4}$')));
        expect(session.isAnonymous, isTrue);
        expect(session.isSignedIn, isTrue);
        verify(() => firebaseAuth.signInAnonymously()).called(1);
        verify(() => user.updateDisplayName(session.displayName)).called(1);
      },
    );

    test(
      'reuses existing signed-in user without creating a new session',
      () async {
        when(() => firebaseAuth.currentUser).thenReturn(user);
        when(() => user.uid).thenReturn('existing-uid');
        when(() => user.displayName).thenReturn('Guest_4242');
        when(() => user.isAnonymous).thenReturn(true);
        when(() => user.getIdToken()).thenAnswer((_) async => 'jwt-token');

        final service = FirebaseAnonymousAuthService(
          firebaseAuth: firebaseAuth,
        );
        final session = await service.ensureSignedIn();
        final token = await service.getIdToken();

        expect(session.uid, 'existing-uid');
        expect(session.displayName, 'Guest_4242');
        expect(token, 'jwt-token');
        verifyNever(() => firebaseAuth.signInAnonymously());
        verifyNever(() => user.updateDisplayName(any()));
      },
    );
  });

  group('UnsupportedPlatformAuthService', () {
    test('returns unsupported session and null token', () async {
      const service = UnsupportedPlatformAuthService();
      final session = await service.ensureSignedIn();

      expect(session.isPlatformSupported, isFalse);
      expect(session.isSignedIn, isFalse);
      expect(await service.getIdToken(), isNull);
    });
  });
}
