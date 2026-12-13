import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Signs the registered account out and resets biometric unlock, so the next
/// bootstrap starts a brand-new anonymous guest.
abstract interface class SignOutUseCase implements UseCase<Unit, NoParams>;

@LazySingleton(as: SignOutUseCase)
final class SignOutUseCaseImpl implements SignOutUseCase {
  const SignOutUseCaseImpl(this._accountRepository, this._biometricRepository);

  final AccountRepository _accountRepository;
  final BiometricRepository _biometricRepository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) async {
    final result = await _accountRepository.signOut();
    if (result.isRight()) {
      // A stale toggle must never lock the next account behind biometrics.
      await _biometricRepository.reset();
    }
    return result;
  }
}
