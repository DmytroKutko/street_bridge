import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/auth/account_auth_service.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:street_bridge/features/auth/data/datasources/account_remote_data_source.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_merge_result_dto.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';
import 'package:street_bridge/features/auth/data/repositories/account_repository_impl.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockAccountAuthService extends Mock implements AccountAuthService;

class _MockAccountRemoteDataSource extends Mock
    implements AccountRemoteDataSource;

class _MockAuthLocalDataSource extends Mock implements AuthLocalDataSource;

class _MockRealtimeConnectionService extends Mock
    implements RealtimeConnectionService;

class _MockRealtimeTokenProvider extends Mock implements RealtimeTokenProvider;

void main() {
  late _MockAccountAuthService auth;
  late _MockAccountRemoteDataSource remote;
  late _MockAuthLocalDataSource local;
  late _MockRealtimeConnectionService realtime;
  late _MockRealtimeTokenProvider tokenProvider;
  late AccountRepositoryImpl repository;

  const guest = AuthIdentity(uid: 'guest-uid', isAnonymous: true);
  const account = AuthIdentity(
    uid: 'account-uid',
    isAnonymous: false,
    email: 'ace@example.com',
    providerIds: ['password'],
  );

  GuestProfileDto profile(AccountType type, {String uid = 'account-uid'}) =>
      GuestProfileDto(
        userId: uid,
        guestCode: '4821',
        displayName: type == AccountType.guest ? 'Guest_4821' : 'NeonAce',
        createdAt: DateTime.utc(2026, 12, 8),
        accountType: type,
      );

  setUpAll(() {
    registerFallbackValue(FederatedAuthProvider.google);
  });

  setUp(() {
    auth = _MockAccountAuthService();
    remote = _MockAccountRemoteDataSource();
    local = _MockAuthLocalDataSource();
    realtime = _MockRealtimeConnectionService();
    tokenProvider = _MockRealtimeTokenProvider();
    repository = AccountRepositoryImpl(
      auth,
      remote,
      local,
      realtime,
      tokenProvider,
      Talker(settings: TalkerSettings(useConsoleLogs: false)),
    );

    when(() => auth.currentIdentity).thenReturn(guest);
    when(() => auth.getIdToken()).thenAnswer((_) async => 'guest-jwt');
    when(() => auth.getIdToken(forceRefresh: true))
        .thenAnswer((_) async => 'guest-jwt');
    when(() => auth.sendEmailVerification()).thenAnswer((_) async {});
    when(() => auth.signOut()).thenAnswer((_) async {});
    when(() => realtime.disconnectGlobalSession()).thenAnswer((_) async {});
    when(() => local.clearCachedProfile()).thenAnswer((_) async {});
    when(() => remote.register(any()))
        .thenAnswer((_) async => profile(AccountType.registered));
    when(() => remote.ensureProfile())
        .thenAnswer((_) async => profile(AccountType.registered));
    when(() => remote.mergeGuest(any())).thenAnswer(
      (_) async => const GuestMergeResultDto(
        merged: true,
        alreadyMerged: false,
        movedMatches: 3,
      ),
    );
  });

  Future<void> prepareGuestWith(int matches) async {
    when(() => remote.fetchHistoryCount()).thenAnswer((_) async => matches);
    await repository.prepareUpgrade();
  }

  void stubEmailSignIn(AuthIdentity identity) {
    when(
      () => auth.signInWithEmail(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => identity);
  }

  group('identity snapshot', () {
    test('should map provider IDs to the sign-in method', () {
      when(() => auth.currentIdentity).thenReturn(
        const AuthIdentity(
          uid: 'u',
          isAnonymous: false,
          providerIds: ['google.com'],
        ),
      );

      expect(repository.currentAccount?.method, AccountSignInMethod.google);
    });

    test('should report anonymous guests', () {
      expect(repository.currentAccount?.isAnonymous, isTrue);
    });
  });

  group('prepareUpgrade', () {
    test(
      'should remember the guest token and return the match count',
      () async {
        when(() => remote.fetchHistoryCount()).thenAnswer((_) async => 4);

        expect(await repository.prepareUpgrade(), const Right<Failure, int>(4));
        verify(() => auth.getIdToken(forceRefresh: true)).called(1);
      },
    );

    test('should do nothing for a non-anonymous user', () async {
      when(() => auth.currentIdentity).thenReturn(account);

      expect(await repository.prepareUpgrade(), const Right<Failure, int>(0));
      verifyNever(() => remote.fetchHistoryCount());
    });
  });

  group('registerWithEmail', () {
    void stubLink() => when(
      () => auth.linkWithEmail(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => account);

    void stubCreate() => when(
      () => auth.createUserWithEmail(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => account);

    Future<Either<Failure, AccountAuthOutcome>> register({
      required bool keep,
    }) => repository.registerWithEmail(
      email: 'ace@example.com',
      password: 'secret123',
      nickname: 'NeonAce',
      keepGuestHistory: keep,
    );

    test('should link the guest when keeping history', () async {
      stubLink();
      await prepareGuestWith(5);

      final result = await register(keep: true);

      expect(
        result,
        const Right<Failure, AccountAuthOutcome>(
          AccountAuthOutcome(needsNickname: false, canOfferGuestImport: false),
        ),
      );
      verifyInOrder([
        () =>
            auth.linkWithEmail(email: 'ace@example.com', password: 'secret123'),
        () => auth.getIdToken(forceRefresh: true),
        () => remote.register('NeonAce'),
        () => auth.sendEmailVerification(),
      ]);
      verify(() => realtime.disconnectGlobalSession()).called(1);
      verify(() => tokenProvider.invalidate()).called(1);
    });

    test(
      'should create a new user when the guest history is declined',
      () async {
        stubCreate();
        await prepareGuestWith(5);

        await register(keep: false);

        verify(
          () => auth.createUserWithEmail(
            email: 'ace@example.com',
            password: 'secret123',
          ),
        ).called(1);
        verifyNever(
          () => auth.linkWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );
      },
    );

    test('should link silently when the guest has no matches', () async {
      stubLink();
      await prepareGuestWith(0);

      await register(keep: false);

      verify(
        () => auth.linkWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });

    test('should map an existing email to EMAIL_IN_USE', () async {
      when(
        () => auth.linkWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(const AccountAuthException('email-already-in-use'));

      final result = await register(keep: true);

      expect(result.getLeft().toNullable()?.code, AuthFailureCodes.emailInUse);
      verifyNever(() => remote.register(any()));
    });

    test(
      'should move to the nickname screen when the nickname is taken',
      () async {
        stubLink();
        when(() => remote.register(any())).thenThrow(
          const ServerException(
            'taken',
            statusCode: 409,
            code: AuthFailureCodes.nicknameTaken,
          ),
        );

        final result = await register(keep: true);

        expect(result.toNullable()?.needsNickname, isTrue);
      },
    );

    test(
      'should not fail when the verification email cannot be sent',
      () async {
        stubLink();
        when(() => auth.sendEmailVerification())
            .thenThrow(const AccountAuthException('too-many-requests'));

        final result = await register(keep: true);

        expect(result.isRight(), isTrue);
      },
    );
  });

  group('signInWithEmail', () {
    Future<Either<Failure, AccountAuthOutcome>> signIn() => repository
        .signInWithEmail(email: 'ace@example.com', password: 'secret123');

    test(
      'should offer the guest import for another UID with history',
      () async {
        await prepareGuestWith(3);
        stubEmailSignIn(account);

        final result = await signIn();

        expect(
          result.toNullable(),
          const AccountAuthOutcome(
            needsNickname: false,
            canOfferGuestImport: true,
            guestMatchCount: 3,
          ),
        );
      },
    );

    test('should not offer an import when the guest had no matches', () async {
      await prepareGuestWith(0);
      stubEmailSignIn(account);

      final result = await signIn();

      expect(result.toNullable()?.canOfferGuestImport, isFalse);
    });

    test('should require a nickname when the profile is missing', () async {
      stubEmailSignIn(account);
      when(() => remote.ensureProfile()).thenThrow(
        const ServerException(
          'register',
          statusCode: 409,
          code: AuthFailureCodes.registrationRequired,
        ),
      );

      final result = await signIn();

      expect(result.toNullable()?.needsNickname, isTrue);
    });

    test(
      'should require a nickname for a linked but unregistered guest row',
      () async {
        stubEmailSignIn(account);
        when(() => remote.ensureProfile())
            .thenAnswer((_) async => profile(AccountType.guest));

        final result = await signIn();

        expect(result.toNullable()?.needsNickname, isTrue);
      },
    );

    test('should map wrong credentials to INVALID_CREDENTIALS', () async {
      when(
        () => auth.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(const AccountAuthException('wrong-password'));

      final result = await signIn();

      expect(
        result.getLeft().toNullable()?.code,
        AuthFailureCodes.invalidCredentials,
      );
    });
  });

  group('importGuestHistory', () {
    test('should return 0 when no guest token is remembered', () async {
      expect(
        await repository.importGuestHistory(),
        const Right<Failure, int>(0),
      );
      verifyNever(() => remote.mergeGuest(any()));
    });

    test('should merge with the remembered guest token', () async {
      await prepareGuestWith(3);
      stubEmailSignIn(account);
      await repository.signInWithEmail(email: 'a@b.co', password: 'secret1');

      final result = await repository.importGuestHistory();

      expect(result, const Right<Failure, int>(3));
      verify(() => remote.mergeGuest('guest-jwt')).called(1);
    });

    test('should forget the token after GUEST_ALREADY_MERGED', () async {
      await prepareGuestWith(3);
      stubEmailSignIn(account);
      await repository.signInWithEmail(email: 'a@b.co', password: 'secret1');
      when(() => remote.mergeGuest(any())).thenThrow(
        const ServerException(
          'merged',
          statusCode: 409,
          code: AuthFailureCodes.guestAlreadyMerged,
        ),
      );

      final first = await repository.importGuestHistory();
      final second = await repository.importGuestHistory();

      expect(first.isLeft(), isTrue);
      expect(second, const Right<Failure, int>(0));
      verify(() => remote.mergeGuest(any())).called(1);
    });

    test('should defer the import until the nickname is registered', () async {
      await prepareGuestWith(3);
      stubEmailSignIn(account);
      when(() => remote.ensureProfile())
          .thenAnswer((_) async => profile(AccountType.guest));
      await repository.signInWithEmail(email: 'a@b.co', password: 'secret1');

      expect(
        await repository.importGuestHistory(),
        const Right<Failure, int>(0),
      );
      verifyNever(() => remote.mergeGuest(any()));

      final registered = await repository.completeRegistration('NeonAce');

      expect(registered.toNullable()?.isRegistered, isTrue);
      verify(() => remote.mergeGuest('guest-jwt')).called(1);
    });

    test('discardGuestImport should drop the remembered token', () async {
      await prepareGuestWith(3);
      repository.discardGuestImport();

      expect(
        await repository.importGuestHistory(),
        const Right<Failure, int>(0),
      );
    });
  });

  group('signInWithSocial', () {
    test(
      'should import automatically when the provider account already exists',
      () async {
        await prepareGuestWith(3);
        when(() => auth.linkWithProvider(any())).thenAnswer(
          (_) async => const FederatedLinkResult(
            identity: account,
            linkedToCurrentUser: false,
          ),
        );

        final result = await repository.signInWithSocial(
          provider: SocialProvider.google,
          keepGuestHistory: true,
        );

        expect(result.toNullable()?.canOfferGuestImport, isFalse);
        verify(() => auth.linkWithProvider(FederatedAuthProvider.google))
            .called(1);
        verify(() => remote.mergeGuest('guest-jwt')).called(1);
      },
    );

    test(
      'should not merge when the provider was linked to the guest',
      () async {
        await prepareGuestWith(3);
        when(() => auth.linkWithProvider(any())).thenAnswer(
          (_) async => const FederatedLinkResult(
            identity: guest,
            linkedToCurrentUser: true,
          ),
        );
        when(
          () => remote.ensureProfile(),
        ).thenAnswer((_) async => profile(AccountType.guest, uid: 'guest-uid'));

        final result = await repository.signInWithSocial(
          provider: SocialProvider.apple,
          keepGuestHistory: true,
        );

        expect(result.toNullable()?.needsNickname, isTrue);
        verifyNever(() => remote.mergeGuest(any()));
      },
    );

    test(
      'should defer the automatic import when a nickname is needed',
      () async {
        await prepareGuestWith(3);
        when(() => auth.linkWithProvider(any())).thenAnswer(
          (_) async => const FederatedLinkResult(
            identity: account,
            linkedToCurrentUser: false,
          ),
        );
        when(() => remote.ensureProfile()).thenThrow(
          const ServerException(
            'register',
            statusCode: 409,
            code: AuthFailureCodes.registrationRequired,
          ),
        );

        await repository.signInWithSocial(
          provider: SocialProvider.google,
          keepGuestHistory: true,
        );
        verifyNever(() => remote.mergeGuest(any()));

        await repository.completeRegistration('NeonAce');

        verify(() => remote.mergeGuest('guest-jwt')).called(1);
      },
    );

    test(
      'should plainly sign in and discard the guest when declined',
      () async {
        await prepareGuestWith(3);
        when(() => auth.signInWithProvider(any()))
            .thenAnswer((_) async => account);

        await repository.signInWithSocial(
          provider: SocialProvider.google,
          keepGuestHistory: false,
        );

        verifyNever(() => auth.linkWithProvider(any()));
        expect(
          await repository.importGuestHistory(),
          const Right<Failure, int>(0),
        );
      },
    );

    test('should map a dismissed provider sheet to CANCELLED', () async {
      when(
        () => auth.linkWithProvider(any()),
      ).thenThrow(const AccountAuthException(AccountAuthException.cancelled));

      final result = await repository.signInWithSocial(
        provider: SocialProvider.google,
        keepGuestHistory: true,
      );

      expect(result.getLeft().toNullable()?.code, AuthFailureCodes.cancelled);
    });
  });

  group('signOut', () {
    test(
      'should drop Realtime, sign out, and clear the cached profile',
      () async {
        final result = await repository.signOut();

        expect(result, const Right<Failure, Unit>(unit));
        verifyInOrder([
          () => realtime.disconnectGlobalSession(),
          () => tokenProvider.invalidate(),
          () => auth.signOut(),
          () => local.clearCachedProfile(),
        ]);
      },
    );
  });
}
