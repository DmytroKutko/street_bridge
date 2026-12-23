import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/core/analytics/screen_view_tracker.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/di/injection.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/localization/app_locales.dart';
import 'package:street_bridge/core/localization/locale_rebuild_scope.dart';
import 'package:street_bridge/core/router/app_router.dart';
import 'package:street_bridge/core/theme/app_theme.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_state.dart';

/// Root Street Bridge widget wrapping [MaterialApp.router], [EasyLocalization],
/// [ResponsiveBreakpoints], and the root [SettingsBloc] for SFX and language
/// preferences.
class StreetBridgeApp extends StatefulWidget {
  const StreetBridgeApp({
    required this.config,
    this.router,
    this.settingsBloc,
    super.key,
  });

  final AppConfig config;
  final GoRouter? router;
  final SettingsBloc? settingsBloc;

  @override
  State<StreetBridgeApp> createState() => _StreetBridgeAppState();
}

class _StreetBridgeAppState extends State<StreetBridgeApp> {
  late final GoRouter _router;
  ScreenViewTracker? _screenViews;

  @override
  void initState() {
    super.initState();
    _router = widget.router ?? createAppRouter();
    if (getIt.isRegistered<AnalyticsService>()) {
      _screenViews = ScreenViewTracker(_router, getIt<AnalyticsService>());
    }
  }

  @override
  void dispose() {
    _screenViews?.dispose();
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = _AppLanguageSync(
      child: MaterialApp.router(
        title: widget.config.flavor.displayName,
        debugShowCheckedModeBanner: widget.config.flavor.isDev,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        routerConfig: _router,
        builder: (context, child) {
          return ResponsiveBreakpoints.builder(
            child: LocaleRebuildScope(child: child ?? const SizedBox.shrink()),
            breakpoints: const [
              Breakpoint(start: 0, end: 599, name: MOBILE),
              Breakpoint(start: 600, end: 1023, name: TABLET),
              Breakpoint(start: 1024, end: 1279, name: DESKTOP),
              Breakpoint(start: 1280, end: double.infinity, name: '4K'),
            ],
          );
        },
      ),
    );

    if (widget.settingsBloc != null) {
      return BlocProvider<SettingsBloc>.value(
        value: widget.settingsBloc!,
        child: app,
      );
    }

    return BlocProvider<SettingsBloc>(
      create: (_) => getIt<SettingsBloc>()..add(const WatchSettingsStarted()),
      child: app,
    );
  }
}

/// Applies the persisted [AppLanguage] choice to `easy_localization`.
class _AppLanguageSync extends StatelessWidget {
  const _AppLanguageSync({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsBloc, SettingsState>(
      listenWhen: (previous, current) =>
          previous.appLanguage != current.appLanguage,
      listener: (context, state) {
        final forced = AppLocales.forcedLocale(state.appLanguage);
        if (forced == null) {
          unawaited(context.resetLocale());
        } else if (context.locale != forced) {
          unawaited(context.setLocale(forced));
        }
      },
      child: child,
    );
  }
}
