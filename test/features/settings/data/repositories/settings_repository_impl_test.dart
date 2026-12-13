import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/core/theme/app_theme.dart';
import 'package:street_bridge/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _InMemoryReactivePreferences implements ReactivePreferences {
  final Map<String, Object?> _store = <String, Object?>{};
  final StreamController<String> _changes =
      StreamController<String>.broadcast();
  bool throwOnPut = false;

  @override
  T get<T>(PreferenceKey<T> key) {
    final value = _store[key.name];
    if (value is T) {
      return value;
    }
    return key.defaultValue;
  }

  @override
  Future<void> put<T>(PreferenceKey<T> key, T value) async {
    if (throwOnPut) {
      throw const CacheException('Disk full');
    }
    _store[key.name] = value;
    _changes.add(key.name);
  }

  @override
  Future<void> delete<T>(PreferenceKey<T> key) async {
    _store.remove(key.name);
    _changes.add(key.name);
  }

  @override
  Stream<T> watch<T>(PreferenceKey<T> key) {
    return Stream<T>.multi((controller) {
      controller.add(get(key));
      final sub = _changes.stream.listen((changedKey) {
        if (changedKey == key.name) {
          controller.add(get(key));
        }
      });
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> dispose() => _changes.close();
}

void main() {
  late _InMemoryReactivePreferences preferences;
  late Talker talker;
  late SettingsRepositoryImpl repository;

  setUp(() {
    preferences = _InMemoryReactivePreferences();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    repository = SettingsRepositoryImpl(preferences, talker);
  });

  tearDown(() async {
    await preferences.dispose();
  });

  group('SettingsRepositoryImpl', () {
    test('should return default AppSettings when preferences are empty', () {
      expect(repository.getSettings(), const AppSettings());
    });

    test('should emit initial settings and react to sfxEnabled and themeMode updates', () async {
      final emissions = <AppSettings>[];
      final subscription = repository.watchSettings().listen(emissions.add);
      await Future<void>.delayed(Duration.zero);

      await repository.setSfxEnabled(enabled: false);
      await preferences.put(PreferenceKeys.themeMode, AppThemeMode.dark);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, const [
        AppSettings(),
        AppSettings(sfxEnabled: false),
        AppSettings(sfxEnabled: false, themeMode: AppThemeMode.dark),
      ]);

      await subscription.cancel();
    });

    test(
      'should map CacheException to CacheFailure when setSfxEnabled fails',
      () async {
        preferences.throwOnPut = true;

        final result = await repository.setSfxEnabled(enabled: false);

        expect(result, const Left<Failure, Unit>(CacheFailure('Disk full')));
      },
    );

    test('should persist appLanguage and emit it to watchers', () async {
      final emissions = <AppSettings>[];
      final subscription = repository.watchSettings().listen(emissions.add);
      await Future<void>.delayed(Duration.zero);

      final result = await repository.setAppLanguage(AppLanguage.uk);
      await Future<void>.delayed(Duration.zero);

      expect(result, const Right<Failure, Unit>(unit));
      expect(repository.getSettings().appLanguage, AppLanguage.uk);
      expect(emissions, const [
        AppSettings(),
        AppSettings(appLanguage: AppLanguage.uk),
      ]);

      await subscription.cancel();
    });

    test(
      'should map CacheException to CacheFailure when setAppLanguage fails',
      () async {
        preferences.throwOnPut = true;

        final result = await repository.setAppLanguage(AppLanguage.en);

        expect(result, const Left<Failure, Unit>(CacheFailure('Disk full')));
      },
    );
  });
}
