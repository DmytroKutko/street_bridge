import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';

/// Disconnects global Realtime presence and signs out the active anonymous guest.
abstract interface class SignOutGuestUseCase implements UseCase<Unit, NoParams>;

@LazySingleton(as: SignOutGuestUseCase)
final class SignOutGuestUseCaseImpl implements SignOutGuestUseCase {
  const SignOutGuestUseCaseImpl(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.signOutGuest();
  }
}
