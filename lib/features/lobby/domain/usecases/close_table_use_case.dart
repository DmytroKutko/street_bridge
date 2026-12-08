import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for closing a private table as the host.
final class CloseTableParams extends Equatable {
  const CloseTableParams({required this.tableId});

  final String tableId;

  @override
  List<Object?> get props => [tableId];
}

/// Closes the table and returns all seated players to Main Menu (host only).
abstract interface class CloseTableUseCase
    implements UseCase<Unit, CloseTableParams>;

@LazySingleton(as: CloseTableUseCase)
final class CloseTableUseCaseImpl implements CloseTableUseCase {
  const CloseTableUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(CloseTableParams params) {
    return _repository.closeTable(params.tableId);
  }
}
