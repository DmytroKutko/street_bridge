import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for leaving a table as any seated player.
final class LeaveTableParams extends Equatable {
  const LeaveTableParams({required this.tableId});

  final String tableId;

  @override
  List<Object?> get props => [tableId];
}

/// Leaves the table (`left_lobby`, `aborted_to_lobby`, or `table_closed`).
abstract interface class LeaveTableUseCase
    implements UseCase<String, LeaveTableParams>;

@LazySingleton(as: LeaveTableUseCase)
final class LeaveTableUseCaseImpl implements LeaveTableUseCase {
  const LeaveTableUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, String>> call(LeaveTableParams params) {
    return _repository.leaveTable(params.tableId);
  }
}
