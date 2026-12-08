import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for pausing an active match when a player stays disconnected past 15s.
final class PauseMatchParams extends Equatable {
  const PauseMatchParams({
    required this.matchId,
    required this.disconnectedUserId,
  });

  final String matchId;
  final String disconnectedUserId;

  @override
  List<Object?> get props => [matchId, disconnectedUserId];
}

/// Idempotently pauses an active match via `POST /game/:matchId/pause`.
abstract interface class PauseMatchUseCase
    implements UseCase<MatchPauseState, PauseMatchParams>;

@LazySingleton(as: PauseMatchUseCase)
final class PauseMatchUseCaseImpl implements PauseMatchUseCase {
  const PauseMatchUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Future<Either<Failure, MatchPauseState>> call(PauseMatchParams params) {
    return _repository.pauseMatch(
      matchId: params.matchId,
      disconnectedUserId: params.disconnectedUserId,
    );
  }
}
