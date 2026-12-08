import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Streams seat Presence join/leave snapshots on `table:<tableId>` for 15s grace tracking.
abstract interface class WatchTablePresenceUseCase
    implements StreamUseCase<TablePresenceSnapshot, String>;

@LazySingleton(as: WatchTablePresenceUseCase)
final class WatchTablePresenceUseCaseImpl implements WatchTablePresenceUseCase {
  const WatchTablePresenceUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Stream<Either<Failure, TablePresenceSnapshot>> call(String tableId) {
    return _repository.watchTablePresence(tableId);
  }
}
