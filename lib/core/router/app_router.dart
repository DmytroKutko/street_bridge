import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/di/injection.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/screens/splash_screen.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_bloc.dart';
import 'package:street_bridge/features/game/presentation/screens/game_table_screen.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_bloc.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_event.dart';
import 'package:street_bridge/features/history/presentation/screens/match_history_screen.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/screens/main_menu_screen.dart';

/// Creates the application [GoRouter] wiring all 4 MVP routes with scoped
/// `@injectable` BLoCs provided strictly at route boundaries.
///
/// Every route except Splash requires a bootstrapped guest session
/// ([isSessionReady]). Without this guard a browser reload on `/#/menu`
/// restores the deep link but skips anonymous sign-in, leaving the app with no
/// Firebase token and a permanently "Reconnecting…" Realtime session.
GoRouter createAppRouter({
  String initialLocation = AppRoutes.splash,
  bool Function()? isSessionReady,
}) {
  final sessionReady =
      isSessionReady ?? () => getIt<AuthRepository>().currentProfile != null;
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) => redirectWithoutSession(
      state.matchedLocation,
      sessionReady: sessionReady(),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) {
          return BlocProvider<AuthBloc>(
            create: (_) =>
                getIt<AuthBloc>()..add(const BootstrapSessionRequested()),
            child: const SplashScreen(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.menu,
        builder: (context, state) {
          final initialToast = state.extra is String
              ? state.extra! as String
              : null;
          return BlocProvider<MenuBloc>(
            create: (_) => getIt<MenuBloc>()..add(const MenuStarted()),
            child: MainMenuScreen(initialToast: initialToast),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.tablePattern,
        builder: (context, state) {
          final tableId = state.pathParameters['tableId'] ?? '';
          return MultiBlocProvider(
            providers: [
              BlocProvider<LobbyBloc>(
                create: (_) =>
                    getIt<LobbyBloc>()..add(LobbySubscribed(tableId: tableId)),
              ),
              BlocProvider<GameBloc>(create: (_) => getIt<GameBloc>()),
            ],
            child: GameTableScreen(
              tableId: tableId,
              audioService: getIt<AudioService>(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) {
          return BlocProvider<HistoryBloc>(
            create: (_) => getIt<HistoryBloc>()..add(const HistoryLoaded()),
            child: const MatchHistoryScreen(),
          );
        },
      ),
    ],
  );
}

/// Sends any non-Splash location to Splash until a guest session exists.
String? redirectWithoutSession(String location, {required bool sessionReady}) {
  if (sessionReady || location == AppRoutes.splash) return null;
  return AppRoutes.splash;
}
