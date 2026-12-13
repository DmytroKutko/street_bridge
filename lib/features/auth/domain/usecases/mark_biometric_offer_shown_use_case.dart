import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Records that the post-sign-in biometric opt-in was shown.
abstract interface class MarkBiometricOfferShownUseCase
    implements UseCase<Unit, NoParams>;

@LazySingleton(as: MarkBiometricOfferShownUseCase)
final class MarkBiometricOfferShownUseCaseImpl
    implements MarkBiometricOfferShownUseCase {
  const MarkBiometricOfferShownUseCaseImpl(this._repository);

  final BiometricRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.markOfferShown();
  }
}
