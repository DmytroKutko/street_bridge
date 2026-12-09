import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/domain/repositories/history_repository.dart';

/// Loads completed (`±125`) match history records ordered newest first.
abstract interface class GetMatchHistoryUseCase
    implements UseCase<List<MatchHistoryRecord>, NoParams>;

@LazySingleton(as: GetMatchHistoryUseCase)
final class GetMatchHistoryUseCaseImpl implements GetMatchHistoryUseCase {
  const GetMatchHistoryUseCaseImpl(this._repository);

  final HistoryRepository _repository;

  @override
  Future<Either<Failure, List<MatchHistoryRecord>>> call(NoParams params) {
    return _repository.getMatchHistory();
  }
}
