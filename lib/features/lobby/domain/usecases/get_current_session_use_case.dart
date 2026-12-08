import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Loads the signed-in guest's active table, reconnectable match, and pending invites.
abstract interface class GetCurrentSessionUseCase
    implements UseCase<CurrentSessionContext, NoParams>;

@LazySingleton(as: GetCurrentSessionUseCase)
final class GetCurrentSessionUseCaseImpl implements GetCurrentSessionUseCase {
  const GetCurrentSessionUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, CurrentSessionContext>> call(NoParams params) {
    return _repository.getCurrentSession();
  }
}
