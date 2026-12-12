import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';
import 'package:uuid/uuid.dart';

/// Parameters for passing the turn after drawing (`POST /game/:matchId/pass-turn`).
final class PassTurnParams extends Equatable {
  const PassTurnParams({
    required this.matchId,
    required this.expectedVersion,
    this.moveId,
  });

  final String matchId;
  final int expectedVersion;
  final String? moveId;

  @override
  List<Object?> get props => [matchId, expectedVersion, moveId];
}

/// Passes the active turn after drawing with UUID idempotency and OCC version check.
abstract interface class PassTurnUseCase
    implements UseCase<MoveReceipt, PassTurnParams>;

@LazySingleton(as: PassTurnUseCase)
final class PassTurnUseCaseImpl implements PassTurnUseCase {
  const PassTurnUseCaseImpl(this._repository);

  static const Uuid _uuid = Uuid();

  final GameRepository _repository;

  @override
  Future<Either<Failure, MoveReceipt>> call(PassTurnParams params) {
    final resolvedMoveId = params.moveId ?? _uuid.v4();
    return _repository.passTurn(
      matchId: params.matchId,
      moveId: resolvedMoveId,
      expectedVersion: params.expectedVersion,
    );
  }
}
