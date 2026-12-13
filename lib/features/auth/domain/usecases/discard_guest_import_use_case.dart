import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Declines the one-time guest history import.
abstract interface class DiscardGuestImportUseCase
    implements SyncUseCase<Unit, NoParams>;

@LazySingleton(as: DiscardGuestImportUseCase)
final class DiscardGuestImportUseCaseImpl implements DiscardGuestImportUseCase {
  const DiscardGuestImportUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Either<Failure, Unit> call(NoParams params) {
    _repository.discardGuestImport();
    return const Right(unit);
  }
}
