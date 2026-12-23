import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_theme.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/analytics/settings_analytics.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_app_language_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_state.dart';

import '../../../../helpers/recording_analytics_service.dart';

class _MockWatchSettingsUseCase extends Mock implements WatchSettingsUseCase;

class _MockSetSfxEnabledUseCase extends Mock implements SetSfxEnabledUseCase;

class _MockSetAppLanguageUseCase extends Mock implements SetAppLanguageUseCase;

void main() {
  late RecordingAnalyticsService analytics;

  setUp(() => analytics = RecordingAnalyticsService());

  late _MockWatchSettingsUseCase watchSettings;
  late _MockSetSfxEnabledUseCase setSfxEnabled;
  late _MockSetAppLanguageUseCase setAppLanguage;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SetSfxEnabledParams(enabled: true));
    registerFallbackValue(
      const SetAppLanguageParams(language: AppLanguage.system),
    );
  });

  setUp(() {
    watchSettings = _MockWatchSettingsUseCase();
    setSfxEnabled = _MockSetSfxEnabledUseCase();
    setAppLanguage = _MockSetAppLanguageUseCase();
  });

  group('SettingsBloc', () {
    test('should stream live settings via emit.forEach and cancel listeners on close', () async {
      final controller = StreamController<Either<Failure, AppSettings>>();
      when(() => watchSettings(any())).thenAnswer((_) => controller.stream);

      final bloc = SettingsBloc(
        watchSettings,
        setSfxEnabled,
        setAppLanguage,
        SettingsAnalytics(analytics),
      );
      final states = <SettingsState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(const WatchSettingsStarted());
      await Future<void>.delayed(Duration.zero);
      expect(controller.hasListener, isTrue);

      controller
        ..add(
          const Right(
            AppSettings(sfxEnabled: false, themeMode: AppThemeMode.dark),
          ),
        )
        ..add(const Right(AppSettings(themeMode: AppThemeMode.light)));
      await Future<void>.delayed(Duration.zero);

      expect(states, const [
        SettingsState(sfxEnabled: false, themeMode: AppThemeMode.dark),
        SettingsState(themeMode: AppThemeMode.light),
      ]);

      await bloc.close();
      await sub.cancel();
      expect(controller.hasListener, isFalse);
      await controller.close();
    });

    blocTest<SettingsBloc, SettingsState>(
      'should process ToggleSfxRequested sequentially in FIFO order',
      build: () {
        when(() => setSfxEnabled(any()))
            .thenAnswer((_) async => const Right(unit));
        return SettingsBloc(
          watchSettings,
          setSfxEnabled,
          setAppLanguage,
          SettingsAnalytics(analytics),
        );
      },
      act: (bloc) {
        bloc
          ..add(const ToggleSfxRequested(enabled: false))
          ..add(const ToggleSfxRequested(enabled: true));
      },
      expect: () => const [SettingsState(sfxEnabled: false), SettingsState()],
      verify: (_) {
        verifyInOrder([
          () => setSfxEnabled(const SetSfxEnabledParams(enabled: false)),
          () => setSfxEnabled(const SetSfxEnabledParams(enabled: true)),
        ]);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'should revert optimistic sfxEnabled update when persistence fails',
      build: () {
        when(() => setSfxEnabled(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Write failed')));
        return SettingsBloc(
          watchSettings,
          setSfxEnabled,
          setAppLanguage,
          SettingsAnalytics(analytics),
        );
      },
      act: (bloc) => bloc.add(const ToggleSfxRequested(enabled: false)),
      expect: () => const [SettingsState(sfxEnabled: false), SettingsState()],
    );

    blocTest<SettingsBloc, SettingsState>(
      'should persist AppLanguageChanged optimistically in FIFO order',
      build: () {
        when(() => setAppLanguage(any()))
            .thenAnswer((_) async => const Right(unit));
        return SettingsBloc(
          watchSettings,
          setSfxEnabled,
          setAppLanguage,
          SettingsAnalytics(analytics),
        );
      },
      act: (bloc) => bloc
        ..add(const AppLanguageChanged(AppLanguage.uk))
        ..add(const AppLanguageChanged(AppLanguage.en)),
      expect: () => const [
        SettingsState(appLanguage: AppLanguage.uk),
        SettingsState(appLanguage: AppLanguage.en),
      ],
      verify: (_) {
        verifyInOrder([
          () => setAppLanguage(
            const SetAppLanguageParams(language: AppLanguage.uk),
          ),
          () => setAppLanguage(
            const SetAppLanguageParams(language: AppLanguage.en),
          ),
        ]);
        expect(analytics.names, List.filled(2, 'language_changed'));
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'should skip persistence when the selected language is unchanged',
      build: () => SettingsBloc(
        watchSettings,
        setSfxEnabled,
        setAppLanguage,
        SettingsAnalytics(analytics),
      ),
      act: (bloc) => bloc.add(const AppLanguageChanged(AppLanguage.system)),
      expect: () => const <SettingsState>[],
      verify: (_) {
        verifyNever(() => setAppLanguage(any()));
        expect(analytics.events, isEmpty);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'should revert the language when persistence fails',
      build: () {
        when(() => setAppLanguage(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Write failed')));
        return SettingsBloc(
          watchSettings,
          setSfxEnabled,
          setAppLanguage,
          SettingsAnalytics(analytics),
        );
      },
      act: (bloc) => bloc.add(const AppLanguageChanged(AppLanguage.uk)),
      expect: () => const [
        SettingsState(appLanguage: AppLanguage.uk),
        SettingsState(),
      ],
      verify: (_) => expect(analytics.events, isEmpty),
    );
  });
}
