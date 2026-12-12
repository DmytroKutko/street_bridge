import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for aborting a paused match (`user_decision` or `disconnect_timeout`).
final class AbortMatchParams extends Equatable {
  const AbortMatchParams({required this.matchId, required this.reason});

  final String matchId;
  final String reason;

  @override
  List<Object?> get props => [matchId, reason];
}

/// Aborts a paused match via `POST /game/:matchId/abort` without recording history.
abstract interface class AbortMatchUseCase
    implements UseCase<AbortMatchOutcome, AbortMatchParams>;

@LazySingleton(as: AbortMatchUseCase)
final class AbortMatchUseCaseImpl implements AbortMatchUseCase {
  const AbortMatchUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Future<Either<Failure, AbortMatchOutcome>> call(AbortMatchParams params) {
    return _repository.abortMatch(
      matchId: params.matchId,
      reason: params.reason,
    );
  }
}
