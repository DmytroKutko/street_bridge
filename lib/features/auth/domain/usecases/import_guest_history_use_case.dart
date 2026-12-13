import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Moves the previous guest's match history into the signed-in account
/// (deferred until the nickname is registered when needed).
abstract interface class ImportGuestHistoryUseCase
    implements UseCase<int, NoParams>;

@LazySingleton(as: ImportGuestHistoryUseCase)
final class ImportGuestHistoryUseCaseImpl implements ImportGuestHistoryUseCase {
  const ImportGuestHistoryUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, int>> call(NoParams params) {
    return _repository.importGuestHistory();
  }
}
