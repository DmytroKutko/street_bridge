import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_theme.dart';

part 'settings_state.freezed.dart';

/// Single immutable state emitted by `SettingsBloc`.
@freezed
abstract class SettingsState with _$SettingsState {
  const factory SettingsState({
    @Default(true) bool sfxEnabled,
    @Default(AppThemeMode.system) AppThemeMode themeMode,
    @Default(AppLanguage.system) AppLanguage appLanguage,
  }) = _SettingsState;
}
