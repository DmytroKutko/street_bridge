import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for kicking a seated guest from the host's table.
final class KickPlayerParams extends Equatable {
  const KickPlayerParams({required this.tableId, required this.targetUserId});

  final String tableId;
  final String targetUserId;

  @override
  List<Object?> get props => [tableId, targetUserId];
}

/// Removes a seated guest player from a waiting or finished table (host only).
abstract interface class KickPlayerUseCase
    implements UseCase<TableLobby, KickPlayerParams>;

@LazySingleton(as: KickPlayerUseCase)
final class KickPlayerUseCaseImpl implements KickPlayerUseCase {
  const KickPlayerUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, TableLobby>> call(KickPlayerParams params) {
    return _repository.kickPlayer(
      tableId: params.tableId,
      targetUserId: params.targetUserId,
    );
  }
}
