import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/domain/repositories/settings_repository.dart';

/// Parameters for [SetSfxEnabledUseCase].
final class SetSfxEnabledParams extends Equatable {
  const SetSfxEnabledParams({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Persists whether gameplay and UI Sound Effects (SFX) are enabled.
abstract interface class SetSfxEnabledUseCase
    implements UseCase<Unit, SetSfxEnabledParams>;

@LazySingleton(as: SetSfxEnabledUseCase)
final class SetSfxEnabledUseCaseImpl implements SetSfxEnabledUseCase {
  const SetSfxEnabledUseCaseImpl(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(SetSfxEnabledParams params) {
    return _repository.setSfxEnabled(enabled: params.enabled);
  }
}
