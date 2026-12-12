import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for subscribing to combined `table:<tableId>` and `hand:<matchId>:<secret>` streams.
final class WatchGameRealtimeParams extends Equatable {
  const WatchGameRealtimeParams({
    required this.tableId,
    required this.matchId,
    this.handChannelTopic,
  });

  final String tableId;
  final String matchId;
  final String? handChannelTopic;

  @override
  List<Object?> get props => [tableId, matchId, handChannelTopic];
}

/// Streams combined public table events and private viewer hand syncs.
abstract interface class WatchGameRealtimeUseCase
    implements StreamUseCase<GameRealtimeEvent, WatchGameRealtimeParams>;

@LazySingleton(as: WatchGameRealtimeUseCase)
final class WatchGameRealtimeUseCaseImpl implements WatchGameRealtimeUseCase {
  const WatchGameRealtimeUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Stream<Either<Failure, GameRealtimeEvent>> call(
    WatchGameRealtimeParams params,
  ) {
    return _repository.watchGameRealtime(
      tableId: params.tableId,
      matchId: params.matchId,
      handChannelTopic: params.handChannelTopic,
    );
  }
}
