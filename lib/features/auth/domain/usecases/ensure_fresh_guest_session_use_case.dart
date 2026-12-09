import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';

/// Provisions a fresh cold-start anonymous guest session and `Guest_XXXX` profile.
abstract interface class EnsureFreshGuestSessionUseCase
    implements UseCase<GuestProfile, NoParams>;

@LazySingleton(as: EnsureFreshGuestSessionUseCase)
final class EnsureFreshGuestSessionUseCaseImpl
    implements EnsureFreshGuestSessionUseCase {
  const EnsureFreshGuestSessionUseCaseImpl(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, GuestProfile>> call(NoParams params) {
    return _repository.ensureFreshGuestSession();
  }
}
