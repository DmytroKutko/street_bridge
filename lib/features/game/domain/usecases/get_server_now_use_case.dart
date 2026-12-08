import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Synchronously returns the server-clock-skew-aligned UTC timestamp for pause countdowns.
abstract interface class GetServerNowUseCase
    implements SyncUseCase<DateTime, NoParams>;

@LazySingleton(as: GetServerNowUseCase)
final class GetServerNowUseCaseImpl implements GetServerNowUseCase {
  const GetServerNowUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Either<Failure, DateTime> call(NoParams params) {
    return Right<Failure, DateTime>(_repository.estimatedServerNow);
  }
}
