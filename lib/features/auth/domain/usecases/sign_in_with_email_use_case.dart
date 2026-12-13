import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Signs into an existing email + password account from the guest session.
abstract interface class SignInWithEmailUseCase
    implements UseCase<AccountAuthOutcome, SignInWithEmailParams>;

@LazySingleton(as: SignInWithEmailUseCase)
final class SignInWithEmailUseCaseImpl implements SignInWithEmailUseCase {
  const SignInWithEmailUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, AccountAuthOutcome>> call(
    SignInWithEmailParams params,
  ) {
    return _repository.signInWithEmail(
      email: params.email.trim(),
      password: params.password,
    );
  }
}

final class SignInWithEmailParams extends Equatable {
  const SignInWithEmailParams({required this.email, required this.password});

  final String email;
  final String password;

  // The password is intentionally excluded so it never shows up in logs.
  @override
  List<Object?> get props => [email];
}
