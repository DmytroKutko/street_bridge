import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for searching `Guest_XXXX` players by 0–4 digits.
final class SearchPlayersParams extends Equatable {
  const SearchPlayersParams({required this.digits, this.limit = 20});

  final String digits;
  final int limit;

  @override
  List<Object?> get props => [digits, limit];
}

/// Searches guest players by digit substring and resolves live availability.
abstract interface class SearchPlayersUseCase
    implements UseCase<List<PlayerSearchResult>, SearchPlayersParams>;

@LazySingleton(as: SearchPlayersUseCase)
final class SearchPlayersUseCaseImpl implements SearchPlayersUseCase {
  const SearchPlayersUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, List<PlayerSearchResult>>> call(
    SearchPlayersParams params,
  ) {
    return _repository.searchPlayers(
      digits: params.digits,
      limit: params.limit,
    );
  }
}
