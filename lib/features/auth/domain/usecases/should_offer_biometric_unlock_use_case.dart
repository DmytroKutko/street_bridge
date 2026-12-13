import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Whether to show the one-time "Sign in with Face ID / fingerprint?" prompt
/// after a successful sign-in: registered account, supported device, toggle
/// off, and never offered before on this device.
abstract interface class ShouldOfferBiometricUnlockUseCase
    implements UseCase<bool, NoParams>;

@LazySingleton(as: ShouldOfferBiometricUnlockUseCase)
final class ShouldOfferBiometricUnlockUseCaseImpl
    implements ShouldOfferBiometricUnlockUseCase {
  const ShouldOfferBiometricUnlockUseCaseImpl(
    this._accountRepository,
    this._biometricRepository,
  );

  final AccountRepository _accountRepository;
  final BiometricRepository _biometricRepository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    final account = _accountRepository.currentAccount;
    if (account == null || account.isAnonymous) {
      return const Right(false);
    }
    if (_biometricRepository.wasOfferShown ||
        _biometricRepository.isUnlockEnabled) {
      return const Right(false);
    }
    return Right(await _biometricRepository.isAvailable());
  }
}
