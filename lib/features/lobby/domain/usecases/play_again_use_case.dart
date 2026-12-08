import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for starting a rematch at a `match_finished` table.
final class PlayAgainParams extends Equatable {
  const PlayAgainParams({required this.tableId});

  final String tableId;

  @override
  List<Object?> get props => [tableId];
}

/// Launches the next match at a finished table preserving `tableLosses` (host only).
abstract interface class PlayAgainUseCase
    implements UseCase<StartMatchResult, PlayAgainParams>;

@LazySingleton(as: PlayAgainUseCase)
final class PlayAgainUseCaseImpl implements PlayAgainUseCase {
  const PlayAgainUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, StartMatchResult>> call(PlayAgainParams params) {
    return _repository.playAgain(params.tableId);
  }
}
