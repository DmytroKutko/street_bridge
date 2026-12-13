import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/core/theme/app_theme.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:street_bridge/features/settings/domain/repositories/settings_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// [SettingsRepository] backed by synchronous & reactive [ReactivePreferences].
@LazySingleton(as: SettingsRepository)
final class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._preferences, this._talker);

  final ReactivePreferences _preferences;
  final Talker _talker;

  @override
  AppSettings getSettings() {
    return AppSettings(
      sfxEnabled: _preferences.get(PreferenceKeys.sfxEnabled),
      themeMode: _preferences.get(PreferenceKeys.themeMode),
      appLanguage: _preferences.get(PreferenceKeys.appLanguage),
    );
  }

  @override
  Stream<AppSettings> watchSettings() {
    late StreamController<AppSettings> controller;
    StreamSubscription<bool>? sfxSub;
    StreamSubscription<AppThemeMode>? themeSub;
    StreamSubscription<AppLanguage>? languageSub;
    var sfxEnabled = _preferences.get(PreferenceKeys.sfxEnabled);
    var themeMode = _preferences.get(PreferenceKeys.themeMode);
    var appLanguage = _preferences.get(PreferenceKeys.appLanguage);

    void emitCurrent() {
      if (!controller.isClosed) {
        controller.add(
          AppSettings(
            sfxEnabled: sfxEnabled,
            themeMode: themeMode,
            appLanguage: appLanguage,
          ),
        );
      }
    }

    controller = StreamController<AppSettings>(
      onListen: () {
        emitCurrent();
        sfxSub = _preferences.watch(PreferenceKeys.sfxEnabled).skip(1).listen((
          value,
        ) {
          sfxEnabled = value;
          emitCurrent();
        }, onError: controller.addError);
        themeSub = _preferences.watch(PreferenceKeys.themeMode).skip(1).listen((
          value,
        ) {
          themeMode = value;
          emitCurrent();
        }, onError: controller.addError);
        languageSub = _preferences
            .watch(PreferenceKeys.appLanguage)
            .skip(1)
            .listen((value) {
              appLanguage = value;
              emitCurrent();
            }, onError: controller.addError);
      },
      onCancel: () async {
        await sfxSub?.cancel();
        await themeSub?.cancel();
        await languageSub?.cancel();
        unawaited(controller.close());
      },
    );

    return controller.stream;
  }

  @override
  Future<Either<Failure, Unit>> setSfxEnabled({required bool enabled}) async {
    try {
      await _preferences.put(PreferenceKeys.sfxEnabled, enabled);
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[SettingsRepository] Failed to persist sfxEnabled=$enabled',
      );
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> setAppLanguage(AppLanguage language) async {
    try {
      await _preferences.put(PreferenceKeys.appLanguage, language);
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[SettingsRepository] Failed to persist appLanguage=${language.name}',
      );
      return Left(mapExceptionToFailure(error));
    }
  }
}
