import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for starting a match from a waiting table lobby.
final class StartMatchParams extends Equatable {
  const StartMatchParams({required this.tableId});

  final String tableId;

  @override
  List<Object?> get props => [tableId];
}

/// Starts a Street Bridge match when 2 to 4 players are seated (host only).
abstract interface class StartMatchUseCase
    implements UseCase<StartMatchResult, StartMatchParams>;

@LazySingleton(as: StartMatchUseCase)
final class StartMatchUseCaseImpl implements StartMatchUseCase {
  const StartMatchUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, StartMatchResult>> call(StartMatchParams params) {
    return _repository.startMatch(params.tableId);
  }
}
