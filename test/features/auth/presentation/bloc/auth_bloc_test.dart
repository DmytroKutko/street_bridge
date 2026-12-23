import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/analytics/auth_analytics.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/usecases/ensure_guest_session_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_account_info_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/is_biometric_unlock_required_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/mark_biometric_offer_shown_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/set_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/should_offer_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/unlock_with_biometrics_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_state.dart';

import '../../../../helpers/recording_analytics_service.dart';

class _MockEnsureGuestSessionUseCase extends Mock
    implements EnsureGuestSessionUseCase;

class _MockGetCachedGuestProfileUseCase extends Mock
    implements GetCachedGuestProfileUseCase;

class _MockGetAccountInfoUseCase extends Mock implements GetAccountInfoUseCase;

class _MockIsBiometricUnlockRequiredUseCase extends Mock
    implements IsBiometricUnlockRequiredUseCase;

class _MockUnlockWithBiometricsUseCase extends Mock
    implements UnlockWithBiometricsUseCase;

class _MockShouldOfferBiometricUnlockUseCase extends Mock
    implements ShouldOfferBiometricUnlockUseCase;

class _MockMarkBiometricOfferShownUseCase extends Mock
    implements MarkBiometricOfferShownUseCase;

class _MockSetBiometricUnlockUseCase extends Mock
    implements SetBiometricUnlockUseCase;

class _MockSignOutUseCase extends Mock implements SignOutUseCase;

void main() {
  late RecordingAnalyticsService analytics;

  setUp(() => analytics = RecordingAnalyticsService());

  late _MockEnsureGuestSessionUseCase ensureGuestSession;
  late _MockGetCachedGuestProfileUseCase getCachedProfile;
  late _MockGetAccountInfoUseCase getAccountInfo;
  late _MockIsBiometricUnlockRequiredUseCase isUnlockRequired;
  late _MockUnlockWithBiometricsUseCase unlock;
  late _MockShouldOfferBiometricUnlockUseCase shouldOffer;
  late _MockMarkBiometricOfferShownUseCase markOfferShown;
  late _MockSetBiometricUnlockUseCase setBiometricUnlock;
  late _MockSignOutUseCase signOut;

  final profile = GuestProfile(
    userId: 'uid-7777',
    guestCode: '7777',
    displayName: 'Guest_7777',
    createdAt: DateTime.utc(2026, 12, 8, 18),
  );

  final registered = profile.copyWith(
    userId: 'acct-1',
    displayName: 'Neon_Ace',
    accountType: AccountType.registered,
  );
  const guestAccount = AccountInfo(
    uid: 'uid-7777',
    method: AccountSignInMethod.anonymous,
  );
  const emailAccount = AccountInfo(
    uid: 'acct-1',
    method: AccountSignInMethod.password,
    email: 'ace@example.com',
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const UnlockWithBiometricsParams(reason: ''));
    registerFallbackValue(const SetBiometricUnlockParams(enabled: true));
  });

  setUp(() {
    ensureGuestSession = _MockEnsureGuestSessionUseCase();
    getCachedProfile = _MockGetCachedGuestProfileUseCase();
    getAccountInfo = _MockGetAccountInfoUseCase();
    isUnlockRequired = _MockIsBiometricUnlockRequiredUseCase();
    unlock = _MockUnlockWithBiometricsUseCase();
    shouldOffer = _MockShouldOfferBiometricUnlockUseCase();
    markOfferShown = _MockMarkBiometricOfferShownUseCase();
    setBiometricUnlock = _MockSetBiometricUnlockUseCase();
    signOut = _MockSignOutUseCase();
    when(() => getCachedProfile(any())).thenReturn(const Right(null));
    when(() => getAccountInfo(any())).thenReturn(const Right(guestAccount));
    when(() => isUnlockRequired(any()))
        .thenAnswer((_) async => const Right(false));
    when(() => shouldOffer(any())).thenAnswer((_) async => const Right(false));
    when(() => markOfferShown(any()))
        .thenAnswer((_) async => const Right(unit));
  });

  AuthBloc buildBloc([AuthAnalytics? auth]) => AuthBloc(
    ensureGuestSession,
    getCachedProfile,
    getAccountInfo,
    isUnlockRequired,
    unlock,
    shouldOffer,
    markOfferShown,
    setBiometricUnlock,
    signOut,
    auth ?? AuthAnalytics(analytics),
  );

  group('AuthBloc analytics', () {
    Future<void> bootstrapTwice(GuestProfile session) async {
      when(() => ensureGuestSession(any()))
          .thenAnswer((_) async => Right(session));
      // The splash creates a new bloc each time; the analytics object is shared.
      final auth = AuthAnalytics(analytics);
      for (var i = 0; i < 2; i += 1) {
        final bloc = buildBloc(auth)..add(const BootstrapSessionRequested());
        await bloc.stream.firstWhere(
          (state) => state.status == AuthStatus.authenticated,
        );
        await bloc.close();
      }
    }

    test('should log a guest session once per guest', () async {
      await bootstrapTwice(profile);

      expect(analytics.names, ['guest_session_started']);
    });

    test('should not log a guest session for a registered account', () async {
      when(() => getAccountInfo(any())).thenReturn(const Right(emailAccount));

      await bootstrapTwice(registered);

      expect(analytics.events, isEmpty);
    });
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'should emit loading then authenticated when BootstrapSessionRequested succeeds',
      build: () {
        when(() => ensureGuestSession(any()))
            .thenAnswer((_) async => Right(profile));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const BootstrapSessionRequested()),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should expose the cached profile while loading, then the authoritative one',
      build: () {
        final cached = profile.copyWith(displayName: 'Guest_OLD');
        when(() => getCachedProfile(any())).thenReturn(Right(cached));
        when(() => ensureGuestSession(any()))
            .thenAnswer((_) async => Right(profile));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const BootstrapSessionRequested()),
      expect: () => [
        AuthState(
          status: AuthStatus.loading,
          profile: profile.copyWith(displayName: 'Guest_OLD'),
        ),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should clear stale failure before loading and emit authenticated on retry',
      build: () {
        var calls = 0;
        when(() => ensureGuestSession(any())).thenAnswer((_) async {
          calls += 1;
          if (calls == 1) {
            return const Left(NetworkFailure('No internet'));
          }
          return Right(profile);
        });
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const BootstrapSessionRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BootstrapSessionRequested());
      },
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        const AuthState(
          status: AuthStatus.failure,
          failure: NetworkFailure('No internet'),
        ),
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should drop duplicate BootstrapSessionRequested while in flight (droppable)',
      build: () {
        final completer = Completer<Either<Failure, GuestProfile>>();
        when(() => ensureGuestSession(any())).thenAnswer((_) {
          Future<void>.delayed(
            const Duration(milliseconds: 20),
            () => completer.complete(Right(profile)),
          );
          return completer.future;
        });
        return buildBloc();
      },
      act: (bloc) {
        bloc
          ..add(const BootstrapSessionRequested())
          ..add(const BootstrapSessionRequested());
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
      verify: (_) {
        verify(() => ensureGuestSession(any())).called(1);
      },
    );
    blocTest<AuthBloc, AuthState>(
      'should route to the nickname step on REGISTRATION_REQUIRED',
      build: () {
        when(() => ensureGuestSession(any())).thenAnswer(
          (_) async => const Left(
            ServerFailure('No profile', code: 'REGISTRATION_REQUIRED'),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const BootstrapSessionRequested()),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        const AuthState(status: AuthStatus.needsNickname),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should require a nickname for a linked account still holding a guest profile',
      build: () {
        when(() => getAccountInfo(any())).thenReturn(const Right(emailAccount));
        when(() => ensureGuestSession(any()))
            .thenAnswer((_) async => Right(profile));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const BootstrapSessionRequested()),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.needsNickname, profile: profile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should stay locked without ensuring the session when unlock is cancelled',
      build: () {
        when(() => isUnlockRequired(any()))
            .thenAnswer((_) async => const Right(true));
        when(() => unlock(any())).thenAnswer((_) async => const Right(false));
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const BootstrapSessionRequested(unlockReason: 'Unlock')),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        const AuthState(status: AuthStatus.locked),
      ],
      verify: (_) => verifyNever(() => ensureGuestSession(any())),
    );

    blocTest<AuthBloc, AuthState>(
      'should unlock on retry and offer biometrics once ready',
      build: () {
        when(() => getAccountInfo(any())).thenReturn(const Right(emailAccount));
        when(() => unlock(any())).thenAnswer((_) async => const Right(true));
        when(() => shouldOffer(any()))
            .thenAnswer((_) async => const Right(true));
        when(() => ensureGuestSession(any()))
            .thenAnswer((_) async => Right(registered));
        return buildBloc();
      },
      seed: () => const AuthState(status: AuthStatus.locked),
      act: (bloc) => bloc.add(const BiometricUnlockRequested(reason: 'Unlock')),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.offerBiometrics, profile: registered),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should mark the offer shown and flag the decline hint on Not now',
      build: buildBloc,
      seed: () =>
          AuthState(status: AuthStatus.offerBiometrics, profile: registered),
      act: (bloc) => bloc.add(const BiometricOfferDecided(enable: false)),
      expect: () => [
        AuthState(
          status: AuthStatus.authenticated,
          profile: registered,
          biometricDeclined: true,
        ),
      ],
      verify: (_) {
        verify(() => markOfferShown(any())).called(1);
        verifyNever(() => setBiometricUnlock(any()));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'should flag a failed enable but still enter the menu',
      build: () {
        when(() => setBiometricUnlock(any())).thenAnswer(
          (_) async =>
              const Left(AuthFailure('cancelled', code: 'BIOMETRIC_FAILED')),
        );
        return buildBloc();
      },
      seed: () =>
          AuthState(status: AuthStatus.offerBiometrics, profile: registered),
      act: (bloc) =>
          bloc.add(const BiometricOfferDecided(enable: true, reason: 'Enable')),
      expect: () => [
        AuthState(
          status: AuthStatus.authenticated,
          profile: registered,
          biometricEnableFailed: true,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should sign out from the lock screen and start a new guest',
      build: () {
        when(() => signOut(any())).thenAnswer((_) async => const Right(unit));
        when(() => ensureGuestSession(any()))
            .thenAnswer((_) async => Right(profile));
        return buildBloc();
      },
      seed: () => AuthState(status: AuthStatus.locked, profile: registered),
      act: (bloc) => bloc.add(const LockedSignOutRequested()),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
    );
  });
}
