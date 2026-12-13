import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/auth/account_auth_service.dart';
import 'package:street_bridge/core/config/google_sign_in_config.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth;

class _MockUser extends Mock implements User;

class _MockUserInfo extends Mock implements UserInfo;

class _MockUserCredential extends Mock implements UserCredential;

class _MockGoogleSignIn extends Mock implements GoogleSignIn;

class _MockGoogleSignInAccount extends Mock implements GoogleSignInAccount;

class _FakeAuthCredential extends Fake implements AuthCredential;

class _FakeAuthProvider extends Fake implements AuthProvider;

void main() {
  late _MockFirebaseAuth firebaseAuth;
  late _MockUser guest;
  late _MockUser account;
  late _MockUserCredential accountCredential;
  late _MockGoogleSignIn googleSignIn;

  const googleConfig = GoogleSignInConfig(
    serverClientId: 'server-client-id',
    iosClientId: '',
  );

  setUpAll(() {
    registerFallbackValue(_FakeAuthCredential());
    registerFallbackValue(_FakeAuthProvider());
  });

  setUp(() {
    firebaseAuth = _MockFirebaseAuth();
    guest = _MockUser();
    account = _MockUser();
    accountCredential = _MockUserCredential();
    googleSignIn = _MockGoogleSignIn();

    when(() => guest.uid).thenReturn('guest-uid');
    when(() => guest.isAnonymous).thenReturn(true);
    when(() => guest.email).thenReturn(null);
    when(() => guest.emailVerified).thenReturn(false);
    when(() => guest.providerData).thenReturn(const []);

    final passwordInfo = _MockUserInfo();
    when(() => passwordInfo.providerId).thenReturn('password');
    when(() => account.uid).thenReturn('account-uid');
    when(() => account.isAnonymous).thenReturn(false);
    when(() => account.email).thenReturn('ace@example.com');
    when(() => account.emailVerified).thenReturn(true);
    when(() => account.providerData).thenReturn([passwordInfo]);
    when(() => accountCredential.user).thenReturn(account);
    when(() => firebaseAuth.signOut()).thenAnswer((_) async {});
  });

  FirebaseAccountAuthService buildService({
    bool isWeb = false,
    TargetPlatform platform = TargetPlatform.android,
    GoogleSignInConfig config = googleConfig,
  }) {
    return FirebaseAccountAuthService(
      googleConfig: config,
      firebaseAuth: firebaseAuth,
      googleSignIn: googleSignIn,
      isWeb: isWeb,
      platform: platform,
      restoreTimeout: const Duration(milliseconds: 20),
    );
  }

  group('FirebaseAccountAuthService identity', () {
    test('should map the Firebase user into an AuthIdentity', () {
      when(() => firebaseAuth.currentUser).thenReturn(account);

      expect(
        buildService().currentIdentity,
        const AuthIdentity(
          uid: 'account-uid',
          isAnonymous: false,
          email: 'ace@example.com',
          emailVerified: true,
          providerIds: ['password'],
        ),
      );
    });

    test(
      'should wait for the persisted user when none is loaded yet',
      () async {
        when(() => firebaseAuth.currentUser).thenReturn(null);
        when(() => firebaseAuth.authStateChanges())
            .thenAnswer((_) => Stream<User?>.value(account));

        final identity = await buildService().restoreIdentity();

        expect(identity?.uid, 'account-uid');
      },
    );
  });

  group('FirebaseAccountAuthService email', () {
    test('should link the email credential to the current guest', () async {
      when(() => firebaseAuth.currentUser).thenReturn(guest);
      when(() => guest.linkWithCredential(any()))
          .thenAnswer((_) async => accountCredential);

      final identity = await buildService().linkWithEmail(
        email: 'ace@example.com',
        password: 'secret123',
      );

      expect(identity.uid, 'account-uid');
      verify(() => guest.linkWithCredential(any())).called(1);
    });

    test('should surface raw Firebase codes as AccountAuthException', () async {
      when(
        () => firebaseAuth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      await expectLater(
        buildService().signInWithEmail(email: 'a@b.co', password: 'x'),
        throwsA(
          isA<AccountAuthException>().having(
            (e) => e.code,
            'code',
            'invalid-credential',
          ),
        ),
      );
    });

    test('should fail with no-current-user when linking while signed out', () {
      when(() => firebaseAuth.currentUser).thenReturn(null);

      expect(
        buildService().linkWithEmail(email: 'a@b.co', password: 'x'),
        throwsA(
          isA<AccountAuthException>().having(
            (e) => e.code,
            'code',
            AccountAuthException.noCurrentUser,
          ),
        ),
      );
    });
  });

  group('FirebaseAccountAuthService federated', () {
    test('should normalize popup dismissal to cancelled on Web', () async {
      when(() => firebaseAuth.currentUser).thenReturn(guest);
      when(() => guest.linkWithPopup(any()))
          .thenThrow(FirebaseAuthException(code: 'popup-closed-by-user'));

      await expectLater(
        buildService(isWeb: true)
            .linkWithProvider(FederatedAuthProvider.google),
        throwsA(
          isA<AccountAuthException>().having(
            (e) => e.code,
            'code',
            AccountAuthException.cancelled,
          ),
        ),
      );
    });

    test('should refuse Sign in with Apple outside iOS', () async {
      when(() => firebaseAuth.currentUser).thenReturn(guest);

      for (final service in [buildService(), buildService(isWeb: true)]) {
        await expectLater(
          service.signInWithProvider(FederatedAuthProvider.apple),
          throwsA(
            isA<AccountAuthException>().having(
              (e) => e.code,
              'code',
              AccountAuthException.providerUnavailable,
            ),
          ),
        );
      }
      verifyNever(() => guest.linkWithPopup(any()));
    });

    test(
      'should sign into the existing account when the credential is in use',
      () async {
        final existing = _FakeAuthCredential();
        when(() => firebaseAuth.currentUser).thenReturn(guest);
        when(() => guest.linkWithPopup(any())).thenThrow(
          FirebaseAuthException(
            code: 'credential-already-in-use',
            credential: existing,
          ),
        );
        when(() => firebaseAuth.signInWithCredential(existing))
            .thenAnswer((_) async => accountCredential);

        final result = await buildService(isWeb: true)
            .linkWithProvider(FederatedAuthProvider.google);

        expect(result.linkedToCurrentUser, isFalse);
        expect(result.identity.uid, 'account-uid');
      },
    );

    test('should link the native Google ID token on Android', () async {
      final googleAccount = _MockGoogleSignInAccount();
      when(
        () => googleSignIn.initialize(
          clientId: any(named: 'clientId'),
          serverClientId: any(named: 'serverClientId'),
        ),
      ).thenAnswer((_) async {});
      when(() => googleSignIn.authenticate())
          .thenAnswer((_) async => googleAccount);
      when(() => googleAccount.authentication)
          .thenReturn(const GoogleSignInAuthentication(idToken: 'google-jwt'));
      when(() => firebaseAuth.currentUser).thenReturn(guest);
      when(() => guest.linkWithCredential(any()))
          .thenAnswer((_) async => accountCredential);

      final result = await buildService().linkWithProvider(
        FederatedAuthProvider.google,
      );

      expect(result.linkedToCurrentUser, isTrue);
      verify(() => googleSignIn.initialize(serverClientId: 'server-client-id'))
          .called(1);
    });

    test('should map a cancelled Google sheet to cancelled', () async {
      when(
        () => googleSignIn.initialize(
          clientId: any(named: 'clientId'),
          serverClientId: any(named: 'serverClientId'),
        ),
      ).thenAnswer((_) async {});
      when(() => googleSignIn.authenticate()).thenThrow(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      );

      await expectLater(
        buildService().signInWithProvider(FederatedAuthProvider.google),
        throwsA(
          isA<AccountAuthException>().having(
            (e) => e.code,
            'code',
            AccountAuthException.cancelled,
          ),
        ),
      );
    });

    test(
      'should fail with provider-unavailable when the client ID is missing',
      () async {
        await expectLater(
          buildService(config: const GoogleSignInConfig.empty())
              .signInWithProvider(FederatedAuthProvider.google),
          throwsA(
            isA<AccountAuthException>().having(
              (e) => e.code,
              'code',
              AccountAuthException.providerUnavailable,
            ),
          ),
        );
        verifyNever(() => googleSignIn.authenticate());
      },
    );
  });

  group('FirebaseAccountAuthService.signOut', () {
    test(
      'should sign out of Firebase without touching an idle Google SDK',
      () async {
        await buildService().signOut();

        verify(() => firebaseAuth.signOut()).called(1);
        verifyNever(() => googleSignIn.signOut());
      },
    );
  });

  group('UnsupportedPlatformAccountAuthService', () {
    test('should report no identity and reject account flows', () async {
      const service = UnsupportedPlatformAccountAuthService();

      expect(service.currentIdentity, isNull);
      expect(await service.getIdToken(), isNull);
      await expectLater(
        service.signInWithEmail(email: 'a@b.co', password: 'x'),
        throwsA(
          isA<AccountAuthException>().having(
            (e) => e.code,
            'code',
            AccountAuthException.unsupportedPlatform,
          ),
        ),
      );
    });
  });
}
