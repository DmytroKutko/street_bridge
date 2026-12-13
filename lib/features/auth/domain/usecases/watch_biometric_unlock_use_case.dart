import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Observes the biometric unlock toggle.
abstract interface class WatchBiometricUnlockUseCase
    implements StreamUseCase<bool, NoParams>;

@LazySingleton(as: WatchBiometricUnlockUseCase)
final class WatchBiometricUnlockUseCaseImpl
    implements WatchBiometricUnlockUseCase {
  const WatchBiometricUnlockUseCaseImpl(this._repository);

  final BiometricRepository _repository;

  @override
  Stream<Either<Failure, bool>> call(NoParams params) {
    return _repository.watchUnlockEnabled().map<Either<Failure, bool>>(
      Right.new,
    );
  }
}
