import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Whether biometric unlock can be offered on this device (never on Web /
/// Linux).
abstract interface class GetBiometricAvailabilityUseCase
    implements UseCase<bool, NoParams>;

@LazySingleton(as: GetBiometricAvailabilityUseCase)
final class GetBiometricAvailabilityUseCaseImpl
    implements GetBiometricAvailabilityUseCase {
  const GetBiometricAvailabilityUseCaseImpl(this._repository);

  final BiometricRepository _repository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return Right(await _repository.isAvailable());
  }
}
