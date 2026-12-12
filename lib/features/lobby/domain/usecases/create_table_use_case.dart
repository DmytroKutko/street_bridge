import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Creates a new private invite-only table with the caller seated as host (`seatIndex: 0`).
abstract interface class CreateTableUseCase
    implements UseCase<TableLobby, NoParams>;

@LazySingleton(as: CreateTableUseCase)
final class CreateTableUseCaseImpl implements CreateTableUseCase {
  const CreateTableUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, TableLobby>> call(NoParams params) {
    return _repository.createTable();
  }
}
