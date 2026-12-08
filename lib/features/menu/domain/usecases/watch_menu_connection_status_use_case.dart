import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart';

/// Observes combined OS network + Realtime socket health for the Main Menu.
abstract interface class WatchMenuConnectionStatusUseCase
    implements StreamUseCase<MenuConnectionStatus, NoParams>;

@LazySingleton(as: WatchMenuConnectionStatusUseCase)
final class WatchMenuConnectionStatusUseCaseImpl
    implements WatchMenuConnectionStatusUseCase {
  const WatchMenuConnectionStatusUseCaseImpl(this._repository);

  final MenuRepository _repository;

  @override
  Stream<Either<Failure, MenuConnectionStatus>> call(NoParams params) {
    return _repository
        .watchConnectionStatus()
        .map<Either<Failure, MenuConnectionStatus>>(Right.new);
  }
}
