import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Remembers the guest identity proof and returns its completed match count
/// before any registration / sign-in flow starts.
abstract interface class PrepareAccountUpgradeUseCase
    implements UseCase<int, NoParams>;

@LazySingleton(as: PrepareAccountUpgradeUseCase)
final class PrepareAccountUpgradeUseCaseImpl
    implements PrepareAccountUpgradeUseCase {
  const PrepareAccountUpgradeUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, int>> call(NoParams params) {
    return _repository.prepareUpgrade();
  }
}
