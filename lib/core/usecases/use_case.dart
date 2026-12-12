import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';

/// Base contract for asynchronous domain UseCases returning `Either<Failure, T>`.
abstract interface class UseCase<Result, Params> {
  Future<Either<Failure, Result>> call(Params params);
}

/// Base contract for synchronous pure-Dart UseCases (e.g., instant card rules).
abstract interface class SyncUseCase<Result, Params> {
  Either<Failure, Result> call(Params params);
}

/// Base contract for reactive streaming UseCases consumed via `emit.forEach`.
abstract interface class StreamUseCase<Result, Params> {
  Stream<Either<Failure, Result>> call(Params params);
}

/// Sentinel parameter object for UseCases that take no arguments.
final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => const [];
}
