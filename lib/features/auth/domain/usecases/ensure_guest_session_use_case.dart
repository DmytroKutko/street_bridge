import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';

/// Restores the persistent anonymous guest session and its `Guest_XXXX`
/// profile (creating them only on first launch or after invalidation).
abstract interface class EnsureGuestSessionUseCase
    implements UseCase<GuestProfile, NoParams>;

@LazySingleton(as: EnsureGuestSessionUseCase)
final class EnsureGuestSessionUseCaseImpl implements EnsureGuestSessionUseCase {
  const EnsureGuestSessionUseCaseImpl(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, GuestProfile>> call(NoParams params) {
    return _repository.ensureGuestSession();
  }
}
