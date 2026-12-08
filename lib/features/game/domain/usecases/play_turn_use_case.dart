import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:uuid/uuid.dart';

/// Parameters for submitting an atomic card turn sequence (`POST /game/:matchId/play-turn`).
final class PlayTurnParams extends Equatable {
  const PlayTurnParams({
    required this.matchId,
    required this.expectedVersion,
    required this.cards,
    this.declaredSuit,
    this.moveId,
  });

  final String matchId;
  final int expectedVersion;
  final List<PlayingCard> cards;
  final CardSuit? declaredSuit;
  final String? moveId;

  @override
  List<Object?> get props => [
    matchId,
    expectedVersion,
    cards,
    declaredSuit,
    moveId,
  ];
}

/// Submits an atomic ordered turn sequence with UUID idempotency and OCC version check.
abstract interface class PlayTurnUseCase
    implements UseCase<MoveReceipt, PlayTurnParams>;

@LazySingleton(as: PlayTurnUseCase)
final class PlayTurnUseCaseImpl implements PlayTurnUseCase {
  const PlayTurnUseCaseImpl(this._repository);

  static const Uuid _uuid = Uuid();

  final GameRepository _repository;

  @override
  Future<Either<Failure, MoveReceipt>> call(PlayTurnParams params) {
    final resolvedMoveId = params.moveId ?? _uuid.v4();
    return _repository.playTurn(
      matchId: params.matchId,
      moveId: resolvedMoveId,
      expectedVersion: params.expectedVersion,
      cards: params.cards,
      declaredSuit: params.declaredSuit,
    );
  }
}
