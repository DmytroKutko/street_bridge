import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Sends the Firebase password reset email.
abstract interface class SendPasswordResetUseCase
    implements UseCase<Unit, SendPasswordResetParams>;

@LazySingleton(as: SendPasswordResetUseCase)
final class SendPasswordResetUseCaseImpl implements SendPasswordResetUseCase {
  const SendPasswordResetUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(SendPasswordResetParams params) {
    return _repository.sendPasswordReset(params.email.trim());
  }
}

final class SendPasswordResetParams extends Equatable {
  const SendPasswordResetParams({required this.email});

  final String email;

  @override
  List<Object?> get props => [email];
}
