import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/domain/repositories/settings_repository.dart';

/// Parameters for [SetAppLanguageUseCase].
final class SetAppLanguageParams extends Equatable {
  const SetAppLanguageParams({required this.language});

  final AppLanguage language;

  @override
  List<Object?> get props => [language];
}

/// Persists the manual UI language choice.
abstract interface class SetAppLanguageUseCase
    implements UseCase<Unit, SetAppLanguageParams>;

@LazySingleton(as: SetAppLanguageUseCase)
final class SetAppLanguageUseCaseImpl implements SetAppLanguageUseCase {
  const SetAppLanguageUseCaseImpl(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(SetAppLanguageParams params) {
    return _repository.setAppLanguage(params.language);
  }
}
