import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:street_bridge/features/settings/domain/repositories/settings_repository.dart';

/// Observes live changes to [AppSettings] starting with the current snapshot.
abstract interface class WatchSettingsUseCase
    implements StreamUseCase<AppSettings, NoParams>;

@LazySingleton(as: WatchSettingsUseCase)
final class WatchSettingsUseCaseImpl implements WatchSettingsUseCase {
  const WatchSettingsUseCaseImpl(this._repository);

  final SettingsRepository _repository;

  @override
  Stream<Either<Failure, AppSettings>> call(NoParams params) {
    return _repository.watchSettings().map<Either<Failure, AppSettings>>(
      Right.new,
    );
  }
}
