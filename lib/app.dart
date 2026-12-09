import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/di/injection.dart';
import 'package:street_bridge/core/router/app_router.dart';
import 'package:street_bridge/core/theme/app_theme.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';

/// Root Street Bridge widget wrapping [MaterialApp.router], [EasyLocalization],
/// [ResponsiveBreakpoints], and the root [SettingsBloc] for SFX preferences.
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

  @override
  void initState() {
    super.initState();
    _router = widget.router ?? createAppRouter();
  }

  @override
  void dispose() {
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp.router(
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
          child: child ?? const SizedBox.shrink(),
          breakpoints: const [
            Breakpoint(start: 0, end: 599, name: MOBILE),
            Breakpoint(start: 600, end: 1023, name: TABLET),
            Breakpoint(start: 1024, end: 1279, name: DESKTOP),
            Breakpoint(start: 1280, end: double.infinity, name: '4K'),
          ],
        );
      },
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
