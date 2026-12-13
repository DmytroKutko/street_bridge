import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/should_offer_biometric_unlock_use_case.dart';

class _MockAccountRepository extends Mock implements AccountRepository;

class _MockBiometricRepository extends Mock implements BiometricRepository;

void main() {
  late _MockAccountRepository accountRepository;
  late _MockBiometricRepository biometricRepository;
  late ShouldOfferBiometricUnlockUseCaseImpl useCase;

  const registered = AccountInfo(
    uid: 'uid',
    method: AccountSignInMethod.password,
  );

  setUp(() {
    accountRepository = _MockAccountRepository();
    biometricRepository = _MockBiometricRepository();
    useCase = ShouldOfferBiometricUnlockUseCaseImpl(
      accountRepository,
      biometricRepository,
    );
    when(() => accountRepository.currentAccount).thenReturn(registered);
    when(() => biometricRepository.wasOfferShown).thenReturn(false);
    when(() => biometricRepository.isUnlockEnabled).thenReturn(false);
    when(() => biometricRepository.isAvailable()).thenAnswer((_) async => true);
  });

  test(
    'should offer once for a registered account on a capable device',
    () async {
      expect(await useCase(const NoParams()), const Right<Failure, bool>(true));
    },
  );

  test('should not offer to anonymous guests', () async {
    when(() => accountRepository.currentAccount).thenReturn(
      const AccountInfo(uid: 'uid', method: AccountSignInMethod.anonymous),
    );

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
    verifyNever(() => biometricRepository.isAvailable());
  });

  test('should not offer again after it was shown', () async {
    when(() => biometricRepository.wasOfferShown).thenReturn(true);

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
  });

  test('should not offer when the toggle is already on', () async {
    when(() => biometricRepository.isUnlockEnabled).thenReturn(true);

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
  });

  test('should not offer on devices without biometrics or PIN', () async {
    when(() => biometricRepository.isAvailable())
        .thenAnswer((_) async => false);

    expect(await useCase(const NoParams()), const Right<Failure, bool>(false));
  });
}
