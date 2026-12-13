import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for nudging the server to play a due bot move.
final class AdvanceBotTurnParams extends Equatable {
  const AdvanceBotTurnParams({
    required this.matchId,
    required this.expectedVersion,
  });

  final String matchId;
  final int expectedVersion;

  @override
  List<Object?> get props => [matchId, expectedVersion];
}

/// Plays exactly one server-side bot command (play/draw/pass) when a bot
/// holds the turn at `expectedVersion`; otherwise returns `advanced: false`.
abstract interface class AdvanceBotTurnUseCase
    implements UseCase<BotMoveResult, AdvanceBotTurnParams>;

@LazySingleton(as: AdvanceBotTurnUseCase)
final class AdvanceBotTurnUseCaseImpl implements AdvanceBotTurnUseCase {
  const AdvanceBotTurnUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Future<Either<Failure, BotMoveResult>> call(AdvanceBotTurnParams params) {
    return _repository.advanceBotTurn(
      matchId: params.matchId,
      expectedVersion: params.expectedVersion,
    );
  }
}
