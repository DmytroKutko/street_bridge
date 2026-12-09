import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/theme/app_theme.dart';

part 'app_settings.freezed.dart';

/// Persisted user preferences for MVP Sound Effects and auxiliary theme mode.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    @Default(true) bool sfxEnabled,
    @Default(AppThemeMode.system) AppThemeMode themeMode,
  }) = _AppSettings;
}
