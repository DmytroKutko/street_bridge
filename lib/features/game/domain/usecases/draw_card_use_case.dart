import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';
import 'package:uuid/uuid.dart';

/// Parameters for drawing one card (`POST /game/:matchId/draw-card`).
final class DrawCardParams extends Equatable {
  const DrawCardParams({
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

/// Draws a single card from the draw deck with UUID idempotency and OCC version check.
abstract interface class DrawCardUseCase
    implements UseCase<MoveReceipt, DrawCardParams>;

@LazySingleton(as: DrawCardUseCase)
final class DrawCardUseCaseImpl implements DrawCardUseCase {
  const DrawCardUseCaseImpl(this._repository);

  static const Uuid _uuid = Uuid();

  final GameRepository _repository;

  @override
  Future<Either<Failure, MoveReceipt>> call(DrawCardParams params) {
    final resolvedMoveId = params.moveId ?? _uuid.v4();
    return _repository.drawCard(
      matchId: params.matchId,
      moveId: resolvedMoveId,
      expectedVersion: params.expectedVersion,
    );
  }
}
