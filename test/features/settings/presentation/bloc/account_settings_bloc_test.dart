import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_account_info_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_biometric_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/resend_email_verification_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/set_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/watch_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_state.dart';

class _MockAccountInfo extends Mock implements GetAccountInfoUseCase;

class _MockCachedProfile extends Mock implements GetCachedGuestProfileUseCase;

class _MockAvailability extends Mock implements GetBiometricAvailabilityUseCase;

class _MockWatch extends Mock implements WatchBiometricUnlockUseCase;

class _MockSet extends Mock implements SetBiometricUnlockUseCase;

class _MockResend extends Mock implements ResendEmailVerificationUseCase;

class _MockSignOut extends Mock implements SignOutUseCase;

void main() {
  late _MockAccountInfo accountInfo;
  late _MockCachedProfile cachedProfile;
  late _MockAvailability availability;
  late _MockWatch watch;
  late _MockSet setUnlock;
  late _MockResend resend;
  late _MockSignOut signOut;
  late StreamController<Either<Failure, bool>> toggle;

  const account = AccountInfo(
    uid: 'acct-1',
    method: AccountSignInMethod.password,
    email: 'ace@example.com',
  );
  final profile = GuestProfile(
    userId: 'acct-1',
    guestCode: '1234',
    displayName: 'Neon_Ace',
    createdAt: DateTime.utc(2026, 12, 12),
    accountType: AccountType.registered,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SetBiometricUnlockParams(enabled: true));
  });

  setUp(() {
    accountInfo = _MockAccountInfo();
    cachedProfile = _MockCachedProfile();
    availability = _MockAvailability();
    watch = _MockWatch();
    setUnlock = _MockSet();
    resend = _MockResend();
    signOut = _MockSignOut();
    toggle = StreamController<Either<Failure, bool>>.broadcast();
    when(() => accountInfo(any())).thenReturn(const Right(account));
    when(() => cachedProfile(any())).thenReturn(Right(profile));
    when(() => availability(any())).thenAnswer((_) async => const Right(true));
    when(() => watch(any())).thenAnswer((_) => toggle.stream);
  });

  tearDown(() => toggle.close());

  AccountSettingsBloc buildBloc() => AccountSettingsBloc(
    accountInfo,
    cachedProfile,
    availability,
    watch,
    setUnlock,
    resend,
    signOut,
  );

  blocTest<AccountSettingsBloc, AccountSettingsState>(
    'loads the registered account and follows the biometric toggle',
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const AccountSettingsStarted());
      await Future<void>.delayed(Duration.zero);
      toggle.add(const Right(true));
    },
    expect: () => [
      AccountSettingsState(
        status: AccountSettingsStatus.ready,
        account: account,
        profile: profile,
        biometricAvailable: true,
      ),
      AccountSettingsState(
        status: AccountSettingsStatus.ready,
        account: account,
        profile: profile,
        biometricAvailable: true,
        biometricEnabled: true,
      ),
    ],
    verify: (bloc) {
      expect(bloc.state.isRegistered, isTrue);
      expect(bloc.state.needsEmailVerification, isTrue);
    },
  );

  blocTest<AccountSettingsBloc, AccountSettingsState>(
    'logout confirm signs out',
    build: () {
      when(() => signOut(any())).thenAnswer((_) async => const Right(unit));
      return buildBloc();
    },
    seed: () => const AccountSettingsState(
      status: AccountSettingsStatus.ready,
      isLogoutConfirmOpen: true,
    ),
    act: (bloc) => bloc.add(const LogoutConfirmed()),
    expect: () => [
      const AccountSettingsState(status: AccountSettingsStatus.signingOut),
      const AccountSettingsState(status: AccountSettingsStatus.signedOut),
    ],
  );

  blocTest<AccountSettingsBloc, AccountSettingsState>(
    'failed biometric enable surfaces the failure',
    build: () {
      when(() => setUnlock(any())).thenAnswer(
        (_) async => const Left(AuthFailure('no', code: 'BIOMETRIC_FAILED')),
      );
      return buildBloc();
    },
    act: (bloc) =>
        bloc.add(const BiometricUnlockToggled(enabled: true, reason: 'Enable')),
    expect: () => [
      const AccountSettingsState(
        failure: AuthFailure('no', code: 'BIOMETRIC_FAILED'),
      ),
    ],
  );
}
