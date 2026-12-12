import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';

/// Disconnects global Realtime presence on Exit while keeping the persistent
/// anonymous identity for the next launch.
abstract interface class DisconnectGuestSessionUseCase
    implements UseCase<Unit, NoParams>;

@LazySingleton(as: DisconnectGuestSessionUseCase)
final class DisconnectGuestSessionUseCaseImpl
    implements DisconnectGuestSessionUseCase {
  const DisconnectGuestSessionUseCaseImpl(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.disconnectGuestSession();
  }
}
