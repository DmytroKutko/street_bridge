import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Cold-start gate: the persisted registered session must be unlocked with
/// biometrics / device PIN before it is used.
abstract interface class IsBiometricUnlockRequiredUseCase
    implements UseCase<bool, NoParams>;

@LazySingleton(as: IsBiometricUnlockRequiredUseCase)
final class IsBiometricUnlockRequiredUseCaseImpl
    implements IsBiometricUnlockRequiredUseCase {
  const IsBiometricUnlockRequiredUseCaseImpl(
    this._accountRepository,
    this._biometricRepository,
  );

  final AccountRepository _accountRepository;
  final BiometricRepository _biometricRepository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    if (!_biometricRepository.isUnlockEnabled) {
      return const Right(false);
    }
    final account = await _accountRepository.restoreAccount();
    if (account == null || account.isAnonymous) {
      return const Right(false);
    }
    // A device whose biometrics were removed falls back to the normal flow
    // instead of locking the player out.
    return Right(await _biometricRepository.isAvailable());
  }
}
