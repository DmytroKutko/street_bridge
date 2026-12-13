import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Turns cold-start biometric unlock on (after one successful prompt) or off.
abstract interface class SetBiometricUnlockUseCase
    implements UseCase<Unit, SetBiometricUnlockParams>;

@LazySingleton(as: SetBiometricUnlockUseCase)
final class SetBiometricUnlockUseCaseImpl implements SetBiometricUnlockUseCase {
  const SetBiometricUnlockUseCaseImpl(this._repository);

  final BiometricRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(SetBiometricUnlockParams params) {
    return _repository.setUnlockEnabled(
      enabled: params.enabled,
      reason: params.reason,
    );
  }
}

final class SetBiometricUnlockParams extends Equatable {
  const SetBiometricUnlockParams({required this.enabled, this.reason = ''});

  final bool enabled;

  /// Localized system prompt text, required when [enabled] is `true`.
  final String reason;

  @override
  List<Object?> get props => [enabled, reason];
}
