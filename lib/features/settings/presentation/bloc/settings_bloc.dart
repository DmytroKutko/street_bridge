import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_state.dart';

/// Manages reactive observation and persistence of user settings (SFX & theme).
@injectable
final class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc(this._watchSettings, this._setSfxEnabled)
    : super(const SettingsState()) {
    on<WatchSettingsStarted>(
      _onWatchSettingsStarted,
      transformer: restartable(),
    );
    on<ToggleSfxRequested>(_onToggleSfxRequested, transformer: sequential());
  }

  final WatchSettingsUseCase _watchSettings;
  final SetSfxEnabledUseCase _setSfxEnabled;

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
}
