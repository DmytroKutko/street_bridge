import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';

class _MockAccountRepository extends Mock implements AccountRepository;

class _MockBiometricRepository extends Mock implements BiometricRepository;

void main() {
  late _MockAccountRepository accountRepository;
  late _MockBiometricRepository biometricRepository;
  late SignOutUseCaseImpl useCase;

  setUp(() {
    accountRepository = _MockAccountRepository();
    biometricRepository = _MockBiometricRepository();
    useCase = SignOutUseCaseImpl(accountRepository, biometricRepository);
    when(() => biometricRepository.reset())
        .thenAnswer((_) async => const Right(unit));
  });

  test('should reset biometric unlock after a successful sign-out', () async {
    when(() => accountRepository.signOut())
        .thenAnswer((_) async => const Right(unit));

    final result = await useCase(const NoParams());

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => biometricRepository.reset()).called(1);
  });

  test('should keep biometric settings when the sign-out fails', () async {
    when(() => accountRepository.signOut())
        .thenAnswer((_) async => const Left(NetworkFailure()));

    final result = await useCase(const NoParams());

    expect(result, const Left<Failure, Unit>(NetworkFailure()));
    verifyNever(() => biometricRepository.reset());
  });
}
