import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for sending a private table invitation to an online player.
final class InvitePlayerParams extends Equatable {
  const InvitePlayerParams({
    required this.tableId,
    required this.inviteeUserId,
  });

  final String tableId;
  final String inviteeUserId;

  @override
  List<Object?> get props => [tableId, inviteeUserId];
}

/// Sends a table invitation from the host to [InvitePlayerParams.inviteeUserId].
abstract interface class InvitePlayerUseCase
    implements UseCase<TableLobby, InvitePlayerParams>;

@LazySingleton(as: InvitePlayerUseCase)
final class InvitePlayerUseCaseImpl implements InvitePlayerUseCase {
  const InvitePlayerUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, TableLobby>> call(InvitePlayerParams params) {
    return _repository.invitePlayer(
      tableId: params.tableId,
      inviteeUserId: params.inviteeUserId,
    );
  }
}
