import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Registers the chosen nickname for the signed-in account.
abstract interface class CompleteRegistrationUseCase
    implements UseCase<GuestProfile, CompleteRegistrationParams>;

@LazySingleton(as: CompleteRegistrationUseCase)
final class CompleteRegistrationUseCaseImpl
    implements CompleteRegistrationUseCase {
  const CompleteRegistrationUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, GuestProfile>> call(
    CompleteRegistrationParams params,
  ) {
    return _repository.completeRegistration(params.nickname.trim());
  }
}

final class CompleteRegistrationParams extends Equatable {
  const CompleteRegistrationParams({required this.nickname});

  final String nickname;

  @override
  List<Object?> get props => [nickname];
}
