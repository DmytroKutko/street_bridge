import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/is_biometric_unlock_required_use_case.dart';

class _MockAccountRepository extends Mock implements AccountRepository;

class _MockBiometricRepository extends Mock implements BiometricRepository;

void main() {
  late _MockAccountRepository accountRepository;
  late _MockBiometricRepository biometricRepository;
  late IsBiometricUnlockRequiredUseCaseImpl useCase;

  setUp(() {
    accountRepository = _MockAccountRepository();
    biometricRepository = _MockBiometricRepository();
    useCase = IsBiometricUnlockRequiredUseCaseImpl(
      accountRepository,
      biometricRepository,
    );
    when(() => biometricRepository.isUnlockEnabled).thenReturn(true);
    when(() => biometricRepository.isAvailable()).thenAnswer((_) async => true);
    when(() => accountRepository.restoreAccount()).thenAnswer(
      (_) async =>
          const AccountInfo(uid: 'uid', method: AccountSignInMethod.google),
    );
  });

  test('should lock a persisted registered session when enabled', () async {
    expect(await useCase(const NoParams()), const Right<Failure, bool>(true));
  });

  test('should skip the lock when the toggle is off', () async {
    when(() => biometricRepository.isUnlockEnabled).thenReturn(false);

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
    verifyNever(() => accountRepository.restoreAccount());
  });

  test('should skip the lock for a guest or missing session', () async {
    when(() => accountRepository.restoreAccount())
        .thenAnswer((_) async => null);

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
  });

  test('should not lock the player out when biometrics were removed', () async {
    when(() => biometricRepository.isAvailable())
        .thenAnswer((_) async => false);

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
  });
}
