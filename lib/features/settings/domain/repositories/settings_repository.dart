import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';

/// Reads, observes, and persists user application settings.
abstract interface class SettingsRepository {
  /// Synchronously returns the current cached [AppSettings].
  AppSettings getSettings();

  /// Seeded stream emitting current [AppSettings] immediately and on changes.
  Stream<AppSettings> watchSettings();

  /// Persists the Sound Effects (SFX) enabled preference.
  Future<Either<Failure, Unit>> setSfxEnabled({required bool enabled});

  /// Persists the manual UI [AppLanguage] choice.
  Future<Either<Failure, Unit>> setAppLanguage(AppLanguage language);
}
