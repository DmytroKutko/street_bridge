import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Returns the current Firebase identity snapshot (`null` when signed out).
abstract interface class GetAccountInfoUseCase
    implements SyncUseCase<AccountInfo?, NoParams>;

@LazySingleton(as: GetAccountInfoUseCase)
final class GetAccountInfoUseCaseImpl implements GetAccountInfoUseCase {
  const GetAccountInfoUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Either<Failure, AccountInfo?> call(NoParams params) {
    return Right(_repository.currentAccount);
  }
}
