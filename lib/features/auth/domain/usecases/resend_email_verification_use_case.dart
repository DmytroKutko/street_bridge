import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Re-sends the verification email for the signed-in email account.
abstract interface class ResendEmailVerificationUseCase
    implements UseCase<Unit, NoParams>;

@LazySingleton(as: ResendEmailVerificationUseCase)
final class ResendEmailVerificationUseCaseImpl
    implements ResendEmailVerificationUseCase {
  const ResendEmailVerificationUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.resendEmailVerification();
  }
}
