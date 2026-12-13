import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/usecases/check_nickname_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/complete_registration_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_state.dart';

class _MockCheck extends Mock implements CheckNicknameAvailabilityUseCase;

class _MockComplete extends Mock implements CompleteRegistrationUseCase;

class _MockSignOut extends Mock implements SignOutUseCase;

void main() {
  late _MockCheck check;
  late _MockComplete complete;
  late _MockSignOut signOut;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const CheckNicknameParams(nickname: ''));
    registerFallbackValue(const CompleteRegistrationParams(nickname: ''));
  });

  setUp(() {
    check = _MockCheck();
    complete = _MockComplete();
    signOut = _MockSignOut();
  });

  NicknameBloc buildBloc() =>
      NicknameBloc(check, complete, signOut, debounce: Duration.zero);

  blocTest<NicknameBloc, NicknameState>(
    'live check reports availability',
    build: () {
      when(() => check(any()))
          .thenAnswer((_) async => const Right(NicknameAvailability.available));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const NicknameInputChanged('Neon_Ace')),
    expect: () => [
      const NicknameState(nicknameCheck: NicknameCheckStatus.checking),
      const NicknameState(nicknameCheck: NicknameCheckStatus.available),
    ],
  );

  blocTest<NicknameBloc, NicknameState>(
    'submit completes registration',
    build: () {
      when(() => complete(any())).thenAnswer(
        (_) async => Right(
          GuestProfile(
            userId: 'acct-1',
            guestCode: '1234',
            displayName: 'Neon_Ace',
            createdAt: DateTime.utc(2026, 12, 12),
            accountType: AccountType.registered,
          ),
        ),
      );
      return buildBloc();
    },
    act: (bloc) => bloc.add(const NicknameSubmitted('Neon_Ace')),
    expect: () => [
      const NicknameState(status: NicknameStatus.submitting),
      const NicknameState(status: NicknameStatus.completed),
    ],
  );

  blocTest<NicknameBloc, NicknameState>(
    'taken nickname keeps the form with the failure',
    build: () {
      when(() => complete(any())).thenAnswer(
        (_) async => const Left(ServerFailure('taken', code: 'NICKNAME_TAKEN')),
      );
      return buildBloc();
    },
    act: (bloc) => bloc.add(const NicknameSubmitted('Neon_Ace')),
    expect: () => [
      const NicknameState(status: NicknameStatus.submitting),
      const NicknameState(
        failure: ServerFailure('taken', code: 'NICKNAME_TAKEN'),
      ),
    ],
  );

  blocTest<NicknameBloc, NicknameState>(
    'sign out returns to a guest',
    build: () {
      when(() => signOut(any())).thenAnswer((_) async => const Right(unit));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const NicknameSignOutRequested()),
    expect: () => [
      const NicknameState(status: NicknameStatus.submitting),
      const NicknameState(status: NicknameStatus.signedOut),
    ],
  );
}
