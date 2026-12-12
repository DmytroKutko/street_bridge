import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for subscribing to a table lobby's Realtime Broadcast + Presence channel.
final class WatchTableLobbyParams extends Equatable {
  const WatchTableLobbyParams({
    required this.tableId,
    this.userId,
    this.displayName,
    this.seatIndex,
  });

  final String tableId;
  final String? userId;
  final String? displayName;
  final int? seatIndex;

  @override
  List<Object?> get props => [tableId, userId, displayName, seatIndex];
}

/// Streams server-authoritative Realtime events for a private table lobby.
abstract interface class WatchTableLobbyUseCase
    implements StreamUseCase<LobbyRealtimeEvent, WatchTableLobbyParams>;

@LazySingleton(as: WatchTableLobbyUseCase)
final class WatchTableLobbyUseCaseImpl implements WatchTableLobbyUseCase {
  const WatchTableLobbyUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Stream<Either<Failure, LobbyRealtimeEvent>> call(
    WatchTableLobbyParams params,
  ) {
    return _repository.watchTableLobby(
      tableId: params.tableId,
      userId: params.userId,
      displayName: params.displayName,
      seatIndex: params.seatIndex,
    );
  }
}
