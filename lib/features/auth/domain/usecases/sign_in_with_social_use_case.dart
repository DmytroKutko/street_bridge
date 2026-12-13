import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Google / Apple sign-in or registration from the guest session.
abstract interface class SignInWithSocialUseCase
    implements UseCase<AccountAuthOutcome, SignInWithSocialParams>;

@LazySingleton(as: SignInWithSocialUseCase)
final class SignInWithSocialUseCaseImpl implements SignInWithSocialUseCase {
  const SignInWithSocialUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, AccountAuthOutcome>> call(
    SignInWithSocialParams params,
  ) {
    return _repository.signInWithSocial(
      provider: params.provider,
      keepGuestHistory: params.keepGuestHistory,
    );
  }
}

final class SignInWithSocialParams extends Equatable {
  const SignInWithSocialParams({
    required this.provider,
    required this.keepGuestHistory,
  });

  final SocialProvider provider;
  final bool keepGuestHistory;

  @override
  List<Object?> get props => [provider, keepGuestHistory];
}
