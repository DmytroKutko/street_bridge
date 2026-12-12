import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';

/// Synchronously reads the device-cached guest profile (or `null`) for an
/// instant nickname while the authoritative session is being restored.
abstract interface class GetCachedGuestProfileUseCase
    implements SyncUseCase<GuestProfile?, NoParams>;

@LazySingleton(as: GetCachedGuestProfileUseCase)
final class GetCachedGuestProfileUseCaseImpl
    implements GetCachedGuestProfileUseCase {
  const GetCachedGuestProfileUseCaseImpl(this._repository);

  final AuthRepository _repository;

  @override
  Either<Failure, GuestProfile?> call(NoParams params) {
    return Right(_repository.getCachedProfile());
  }
}
