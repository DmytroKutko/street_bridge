import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_theme.dart';

part 'app_settings.freezed.dart';

/// Persisted user preferences: Sound Effects, auxiliary theme mode and the
/// UI language.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    @Default(true) bool sfxEnabled,
    @Default(AppThemeMode.system) AppThemeMode themeMode,
    @Default(AppLanguage.system) AppLanguage appLanguage,
  }) = _AppSettings;
}
