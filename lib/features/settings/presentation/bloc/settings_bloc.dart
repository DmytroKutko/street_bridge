import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/analytics/settings_analytics.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_app_language_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_state.dart';

/// Manages reactive observation and persistence of user settings (SFX, theme
/// and UI language).
@injectable
final class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc(
    this._watchSettings,
    this._setSfxEnabled,
    this._setAppLanguage,
    this._analytics,
  ) : super(const SettingsState()) {
    on<WatchSettingsStarted>(
      _onWatchSettingsStarted,
      transformer: restartable(),
    );
    on<ToggleSfxRequested>(_onToggleSfxRequested, transformer: sequential());
    on<AppLanguageChanged>(_onAppLanguageChanged, transformer: sequential());
  }

  final WatchSettingsUseCase _watchSettings;
  final SetSfxEnabledUseCase _setSfxEnabled;
  final SetAppLanguageUseCase _setAppLanguage;
  final SettingsAnalytics _analytics;

  Future<void> _onWatchSettingsStarted(
    WatchSettingsStarted event,
    Emitter<SettingsState> emit,
  ) async {
    await emit.forEach<Either<Failure, AppSettings>>(
      _watchSettings(const NoParams()),
      onData: (result) => result.fold(
        (_) => state,
        (settings) => state.copyWith(
          sfxEnabled: settings.sfxEnabled,
          themeMode: settings.themeMode,
          appLanguage: settings.appLanguage,
        ),
      ),
    );
  }

  Future<void> _onToggleSfxRequested(
    ToggleSfxRequested event,
    Emitter<SettingsState> emit,
  ) async {
    final previous = state.sfxEnabled;
    emit(state.copyWith(sfxEnabled: event.enabled));

    final result = await _setSfxEnabled(
      SetSfxEnabledParams(enabled: event.enabled),
    );
    result.fold((_) => emit(state.copyWith(sfxEnabled: previous)), (_) {});
  }

  Future<void> _onAppLanguageChanged(
    AppLanguageChanged event,
    Emitter<SettingsState> emit,
  ) async {
    final previous = state.appLanguage;
    if (previous == event.language) return;
    emit(state.copyWith(appLanguage: event.language));

    final result = await _setAppLanguage(
      SetAppLanguageParams(language: event.language),
    );
    result.fold(
      (_) => emit(state.copyWith(appLanguage: previous)),
      (_) => _analytics.languageChanged(event.language),
    );
  }
}
