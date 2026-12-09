import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart';

/// Parameters for resuming a paused multiplayer match from the Main Menu.
final class ResumePausedMatchParams extends Equatable {
  const ResumePausedMatchParams({required this.matchId});

  final String matchId;

  @override
  List<Object?> get props => [matchId];
}

/// Resumes a paused match (`POST /game/:matchId/resume`) and returns its `tableId`.
abstract interface class ResumePausedMatchUseCase
    implements UseCase<String, ResumePausedMatchParams>;

@LazySingleton(as: ResumePausedMatchUseCase)
final class ResumePausedMatchUseCaseImpl implements ResumePausedMatchUseCase {
  const ResumePausedMatchUseCaseImpl(this._repository);

  final MenuRepository _repository;

  @override
  Future<Either<Failure, String>> call(ResumePausedMatchParams params) {
    return _repository.resumePausedMatch(params.matchId);
  }
}
