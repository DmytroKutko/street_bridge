import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';

/// Parameters for reconnecting to and resuming a paused match.
final class ResumeMatchParams extends Equatable {
  const ResumeMatchParams({required this.matchId});

  final String matchId;

  @override
  List<Object?> get props => [matchId];
}

/// Reconnects the caller and resumes a paused match via `POST /game/:matchId/resume`.
abstract interface class ResumeMatchUseCase
    implements UseCase<ResumeMatchResult, ResumeMatchParams>;

@LazySingleton(as: ResumeMatchUseCase)
final class ResumeMatchUseCaseImpl implements ResumeMatchUseCase {
  const ResumeMatchUseCaseImpl(this._repository);

  final GameRepository _repository;

  @override
  Future<Either<Failure, ResumeMatchResult>> call(ResumeMatchParams params) {
    return _repository.resumeMatch(params.matchId);
  }
}
