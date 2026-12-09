import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for cancelling a host's pending table invitation.
final class CancelInviteParams extends Equatable {
  const CancelInviteParams({required this.tableId, required this.inviteId});

  final String tableId;
  final String inviteId;

  @override
  List<Object?> get props => [tableId, inviteId];
}

/// Cancels a pending table invitation and frees its opponent slot.
abstract interface class CancelInviteUseCase
    implements UseCase<TableLobby, CancelInviteParams>;

@LazySingleton(as: CancelInviteUseCase)
final class CancelInviteUseCaseImpl implements CancelInviteUseCase {
  const CancelInviteUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, TableLobby>> call(CancelInviteParams params) {
    return _repository.cancelInvite(
      tableId: params.tableId,
      inviteId: params.inviteId,
    );
  }
}
