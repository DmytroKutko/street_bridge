import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart';

/// Streams real-time `user:<uid>` invitations, cancellations, and kick notices.
abstract interface class WatchIncomingUserEventsUseCase
    implements StreamUseCase<MenuRealtimeEvent, NoParams>;

@LazySingleton(as: WatchIncomingUserEventsUseCase)
final class WatchIncomingUserEventsUseCaseImpl
    implements WatchIncomingUserEventsUseCase {
  const WatchIncomingUserEventsUseCaseImpl(this._repository);

  final MenuRepository _repository;

  @override
  Stream<Either<Failure, MenuRealtimeEvent>> call(NoParams params) {
    return _repository
        .watchIncomingUserEvents()
        .map<Either<Failure, MenuRealtimeEvent>>(Right.new);
  }
}
