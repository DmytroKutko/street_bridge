import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/analytics/auth_analytics.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:street_bridge/features/auth/domain/usecases/check_nickname_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/discard_guest_import_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/import_guest_history_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/prepare_account_upgrade_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/register_with_email_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/send_password_reset_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_in_with_email_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_in_with_social_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';

import '../../../../helpers/recording_analytics_service.dart';

class _MockPrepare extends Mock implements PrepareAccountUpgradeUseCase;

class _MockRegister extends Mock implements RegisterWithEmailUseCase;

class _MockSignIn extends Mock implements SignInWithEmailUseCase;

class _MockSocial extends Mock implements SignInWithSocialUseCase;

class _MockImport extends Mock implements ImportGuestHistoryUseCase;

class _MockDiscard extends Mock implements DiscardGuestImportUseCase;

class _MockCheckNickname extends Mock
    implements CheckNicknameAvailabilityUseCase;

class _MockReset extends Mock implements SendPasswordResetUseCase;

void main() {
  late RecordingAnalyticsService analytics;

  setUp(() => analytics = RecordingAnalyticsService());

  late _MockPrepare prepare;
  late _MockRegister register;
  late _MockSignIn signIn;
  late _MockSocial social;
  late _MockImport importHistory;
  late _MockDiscard discard;
  late _MockCheckNickname checkNickname;
  late _MockReset reset;

  const done = AccountAuthOutcome(
    needsNickname: false,
    canOfferGuestImport: false,
  );
  const idleWithHistory = AccountState(
    status: AccountStatus.idle,
    guestMatchCount: 3,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      const RegisterWithEmailParams(
        email: '',
        password: '',
        nickname: '',
        keepGuestHistory: true,
      ),
    );
    registerFallbackValue(const SignInWithEmailParams(email: '', password: ''));
    registerFallbackValue(
      const SignInWithSocialParams(
        provider: SocialProvider.google,
        keepGuestHistory: true,
      ),
    );
    registerFallbackValue(const CheckNicknameParams(nickname: ''));
    registerFallbackValue(const SendPasswordResetParams(email: ''));
  });

  setUp(() {
    prepare = _MockPrepare();
    register = _MockRegister();
    signIn = _MockSignIn();
    social = _MockSocial();
    importHistory = _MockImport();
    discard = _MockDiscard();
    checkNickname = _MockCheckNickname();
    reset = _MockReset();
    when(() => discard(any())).thenReturn(const Right(unit));
  });

  AccountBloc buildBloc() => AccountBloc(
    prepare,
    register,
    signIn,
    social,
    importHistory,
    discard,
    checkNickname,
    reset,
    AuthAnalytics(analytics),
    nicknameDebounce: Duration.zero,
  );

  blocTest<AccountBloc, AccountState>(
    'AccountStarted loads the guest match count',
    build: () {
      when(() => prepare(any())).thenAnswer((_) async => const Right(4));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AccountStarted()),
    expect: () => [
      const AccountState(),
      const AccountState(status: AccountStatus.idle, guestMatchCount: 4),
    ],
  );

  blocTest<AccountBloc, AccountState>(
    'register with history asks first, then links on Yes',
    build: () {
      when(() => register(any())).thenAnswer((_) async => const Right(done));
      return buildBloc();
    },
    seed: () => idleWithHistory.copyWith(mode: AccountMode.register),
    act: (bloc) async {
      bloc.add(
        const AccountEmailSubmitted(
          email: 'a@b.co',
          password: 'secret1',
          nickname: 'Neon_Ace',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      bloc.add(const AccountImportDecided(accept: true));
    },
    skip: 1,
    expect: () => [
      isA<AccountState>().having(
        (s) => s.status,
        'status',
        AccountStatus.submitting,
      ),
      isA<AccountState>().having(
        (s) => s.verificationEmailSent,
        'verificationEmailSent',
        true,
      ),
      isA<AccountState>().having(
        (s) => s.status,
        'status',
        AccountStatus.completed,
      ),
    ],
    verify: (_) {
      final params =
          verify(() => register(captureAny())).captured.single
              as RegisterWithEmailParams;
      expect(params.keepGuestHistory, isTrue);
      expect(params.nickname, 'Neon_Ace');
      expect(analytics.names, ['sign_up']);
      expect(analytics.events.single.parameters, {'method': 'password'});
    },
  );

  blocTest<AccountBloc, AccountState>(
    'register "No" creates a new account without keeping the guest UID',
    build: () {
      when(() => register(any())).thenAnswer((_) async => const Right(done));
      return buildBloc();
    },
    seed: () => idleWithHistory.copyWith(
      mode: AccountMode.register,
      status: AccountStatus.awaitingImportDecision,
      importContext: ImportPromptContext.register,
    ),
    act: (bloc) async {
      // Re-enter through the submit path so the pending params are captured.
      bloc
        ..add(const AccountModeChanged(AccountMode.register))
        ..add(
          const AccountEmailSubmitted(
            email: 'a@b.co',
            password: 'secret1',
            nickname: 'Neon_Ace',
          ),
        );
      await Future<void>.delayed(Duration.zero);
      bloc.add(const AccountImportDecided(accept: false));
    },
    verify: (_) {
      final params =
          verify(() => register(captureAny())).captured.single
              as RegisterWithEmailParams;
      expect(params.keepGuestHistory, isFalse);
    },
  );

  blocTest<AccountBloc, AccountState>(
    'sign in into another account offers the one-time import, Yes merges',
    build: () {
      when(() => signIn(any())).thenAnswer(
        (_) async => const Right(
          AccountAuthOutcome(
            needsNickname: false,
            canOfferGuestImport: true,
            guestMatchCount: 3,
          ),
        ),
      );
      when(() => importHistory(any())).thenAnswer((_) async => const Right(3));
      return buildBloc();
    },
    seed: () => idleWithHistory,
    act: (bloc) async {
      bloc.add(const AccountEmailSubmitted(email: 'a@b.co', password: 'pw'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const AccountImportDecided(accept: true));
    },
    expect: () => [
      idleWithHistory.copyWith(status: AccountStatus.submitting),
      idleWithHistory.copyWith(
        status: AccountStatus.awaitingImportDecision,
        importContext: ImportPromptContext.signIn,
      ),
      idleWithHistory.copyWith(status: AccountStatus.submitting),
      idleWithHistory.copyWith(
        status: AccountStatus.submitting,
        importedMatches: 3,
      ),
      idleWithHistory.copyWith(
        status: AccountStatus.completed,
        importedMatches: 3,
      ),
    ],
    verify: (_) {
      expect(analytics.names, ['login']);
      expect(analytics.events.single.parameters, {'method': 'password'});
    },
  );

  blocTest<AccountBloc, AccountState>(
    'declining the sign-in import discards it',
    build: buildBloc,
    seed: () => idleWithHistory,
    act: (bloc) async {
      when(() => signIn(any())).thenAnswer(
        (_) async => const Right(
          AccountAuthOutcome(needsNickname: true, canOfferGuestImport: true),
        ),
      );
      bloc.add(const AccountEmailSubmitted(email: 'a@b.co', password: 'pw'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const AccountImportDecided(accept: false));
    },
    verify: (bloc) {
      verify(() => discard(any())).called(1);
      verifyNever(() => importHistory(any()));
      expect(bloc.state.status, AccountStatus.needsNickname);
      // Not registered yet: `NicknameBloc` reports the sign-up.
      expect(analytics.events, isEmpty);
    },
  );

  blocTest<AccountBloc, AccountState>(
    'social without guest history links directly',
    build: () {
      when(() => social(any())).thenAnswer((_) async => const Right(done));
      return buildBloc();
    },
    seed: () => const AccountState(status: AccountStatus.idle),
    act: (bloc) => bloc.add(const AccountSocialRequested(SocialProvider.apple)),
    verify: (bloc) {
      final params =
          verify(() => social(captureAny())).captured.single
              as SignInWithSocialParams;
      expect(params.provider, SocialProvider.apple);
      expect(params.keepGuestHistory, isTrue);
      expect(bloc.state.status, AccountStatus.completed);
      expect(analytics.names, ['login']);
      expect(analytics.events.single.parameters, {'method': 'apple'});
    },
  );

  blocTest<AccountBloc, AccountState>(
    'failures return to idle with the failure',
    build: () {
      when(() => signIn(any())).thenAnswer(
        (_) async =>
            const Left(AuthFailure('wrong', code: 'INVALID_CREDENTIALS')),
      );
      return buildBloc();
    },
    seed: () => const AccountState(status: AccountStatus.idle),
    act: (bloc) =>
        bloc.add(const AccountEmailSubmitted(email: 'a@b.co', password: 'x')),
    expect: () => [
      const AccountState(status: AccountStatus.submitting),
      const AccountState(
        status: AccountStatus.idle,
        failure: AuthFailure('wrong', code: 'INVALID_CREDENTIALS'),
      ),
    ],
    verify: (_) => expect(analytics.events, isEmpty),
  );

  blocTest<AccountBloc, AccountState>(
    'nickname check maps availability',
    build: () {
      when(() => checkNickname(any()))
          .thenAnswer((_) async => const Right(NicknameAvailability.taken));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AccountNicknameChanged('Neon_Ace')),
    expect: () => [
      const AccountState(nicknameCheck: NicknameCheckStatus.checking),
      const AccountState(nicknameCheck: NicknameCheckStatus.taken),
    ],
  );

  blocTest<AccountBloc, AccountState>(
    'password reset flags success',
    build: () {
      when(() => reset(any())).thenAnswer((_) async => const Right(unit));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AccountPasswordResetRequested('a@b.co')),
    expect: () => [const AccountState(passwordResetSent: true)],
  );
}
