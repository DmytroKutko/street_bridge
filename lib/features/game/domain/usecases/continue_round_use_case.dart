import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for confirming the round results (Continue).
final class ContinueRoundParams extends Equatable {
  const ContinueRoundParams({required this.matchId});

  final String matchId;

  @override
  List<Object?> get props => [matchId];
}

/// Confirms the round-end results for the caller's seat via
/// `POST /game/:matchId/round/continue`; the server deals the next round once
/// every seat confirmed (or the AFK deadline passed).
abstract interface class ContinueRoundUseCase
    implements UseCase<MultiplayerPlayerView, ContinueRoundParams>;

@LazySingleton(as: ContinueRoundUseCase)
final class ContinueRoundUseCaseImpl implements ContinueRoundUseCase {
  const ContinueRoundUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Future<Either<Failure, MultiplayerPlayerView>> call(
    ContinueRoundParams params,
  ) {
    return _repository.continueRound(params.matchId);
  }
}
