import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';

/// Shows the system biometric / device PIN sheet; `Right(false)` on cancel.
abstract interface class UnlockWithBiometricsUseCase
    implements UseCase<bool, UnlockWithBiometricsParams>;

@LazySingleton(as: UnlockWithBiometricsUseCase)
final class UnlockWithBiometricsUseCaseImpl
    implements UnlockWithBiometricsUseCase {
  const UnlockWithBiometricsUseCaseImpl(this._repository);

  final BiometricRepository _repository;

  @override
  Future<Either<Failure, bool>> call(UnlockWithBiometricsParams params) {
    return _repository.authenticate(reason: params.reason);
  }
}

final class UnlockWithBiometricsParams extends Equatable {
  const UnlockWithBiometricsParams({required this.reason});

  /// Localized text shown in the system prompt.
  final String reason;

  @override
  List<Object?> get props => [reason];
}
