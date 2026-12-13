import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Creates an email + password account with a nickname, optionally keeping
/// the guest UID (and thus its history) via `linkWithCredential`.
abstract interface class RegisterWithEmailUseCase
    implements UseCase<AccountAuthOutcome, RegisterWithEmailParams>;

@LazySingleton(as: RegisterWithEmailUseCase)
final class RegisterWithEmailUseCaseImpl implements RegisterWithEmailUseCase {
  const RegisterWithEmailUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, AccountAuthOutcome>> call(
    RegisterWithEmailParams params,
  ) {
    return _repository.registerWithEmail(
      email: params.email.trim(),
      password: params.password,
      nickname: params.nickname.trim(),
      keepGuestHistory: params.keepGuestHistory,
    );
  }
}

final class RegisterWithEmailParams extends Equatable {
  const RegisterWithEmailParams({
    required this.email,
    required this.password,
    required this.nickname,
    required this.keepGuestHistory,
  });

  final String email;
  final String password;
  final String nickname;
  final bool keepGuestHistory;

  // The password is intentionally excluded so it never shows up in logs.
  @override
  List<Object?> get props => [email, nickname, keepGuestHistory];
}
