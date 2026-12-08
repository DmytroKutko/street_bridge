import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for fetching the caller's latest authoritative match view.
final class GetMatchStateParams extends Equatable {
  const GetMatchStateParams({required this.matchId});

  final String matchId;

  @override
  List<Object?> get props => [matchId];
}

/// Fetches the caller's anti-cheat [MultiplayerPlayerView] via `GET /game/:matchId/state`.
abstract interface class GetMatchStateUseCase
    implements UseCase<MultiplayerPlayerView, GetMatchStateParams>;

@LazySingleton(as: GetMatchStateUseCase)
final class GetMatchStateUseCaseImpl implements GetMatchStateUseCase {
  const GetMatchStateUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Future<Either<Failure, MultiplayerPlayerView>> call(
    GetMatchStateParams params,
  ) {
    return _repository.getMatchState(params.matchId);
  }
}
