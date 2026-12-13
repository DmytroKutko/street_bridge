import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for seating a server-driven bot at the host's table.
final class AddBotParams extends Equatable {
  const AddBotParams({required this.tableId});

  final String tableId;

  @override
  List<Object?> get props => [tableId];
}

/// Seats a `Bot_XXXX` in the next open slot of a waiting or finished table
/// (host only); bots are removed again through the regular kick flow.
abstract interface class AddBotUseCase
    implements UseCase<TableLobby, AddBotParams>;

@LazySingleton(as: AddBotUseCase)
final class AddBotUseCaseImpl implements AddBotUseCase {
  const AddBotUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, TableLobby>> call(AddBotParams params) {
    return _repository.addBot(params.tableId);
  }
}
