import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/failure_message.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';
import 'package:street_bridge/features/menu/presentation/flame/main_menu_backdrop_game.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_bottom_status_bar.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_center_panel.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_overlays.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_top_hud_bar.dart';

/// Midnight Club Main Menu hosting the 60 FPS Flame atmospheric backdrop
/// behind a responsive HUD, contextual reconnect banner, Options modal, and
/// live incoming invitation modal.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({this.initialToast, super.key});

  /// Optional one-shot notice passed via `GoRouter` `extra` (e.g., kicked or
  /// table closed notices).
  final String? initialToast;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  late final MainMenuBackdropGame _backdropGame;

  @override
  void initState() {
    super.initState();
    _backdropGame = MainMenuBackdropGame();
    final toast = widget.initialToast;
    if (toast != null && toast.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showSnackBar(context, _resolveToast(toast), isError: false);
        }
      });
    }
  }

  /// Stops the backdrop while an opaque route (the rules) covers the menu.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TickerMode.valuesOf(context).enabled) {
      _backdropGame.resumeEngine();
    } else {
      _backdropGame.pauseEngine();
    }
  }

  String _resolveToast(String raw) => switch (raw) {
    'invite.cancelled' ||
    'invite.expired' ||
    'invite.kicked_toast' ||
    'main_menu.table_closed_notice' ||
    'main_menu.host_disconnected_notice' => raw.tr(),
    _ => raw,
  };

  String _resolveFailure(Failure failure) => failureMessage(failure);

  void _showSnackBar(
    BuildContext context,
    String message, {
    required bool isError,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceHud,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: isError ? AppColors.statusError : AppColors.borderHud,
              width: 1.5,
            ),
          ),
          content: Text(
            message,
            style: AppTypography.body(fontSize: 14, color: AppColors.textLight),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<MenuBloc, MenuState>(
          listenWhen: (previous, current) =>
              previous.navigateToTableId != current.navigateToTableId &&
              current.navigateToTableId != null,
          listener: (context, state) {
            final tableId = state.navigateToTableId;
            if (tableId == null) return;
            context.read<MenuBloc>().add(const MenuNavigationConsumed());
            context.go(AppRoutes.table(tableId));
          },
        ),
        BlocListener<MenuBloc, MenuState>(
          listenWhen: (previous, current) =>
              (current.toastMessage != null &&
                  current.toastMessage != previous.toastMessage) ||
              (current.failure != null && current.failure != previous.failure),
          listener: (context, state) {
            final toast = state.toastMessage;
            final failure = state.failure;
            if (toast != null) {
              _showSnackBar(context, _resolveToast(toast), isError: false);
            } else if (failure != null) {
              _showSnackBar(context, _resolveFailure(failure), isError: true);
            }
            context.read<MenuBloc>().add(const MenuToastConsumed());
          },
        ),
        BlocListener<MenuBloc, MenuState>(
          listenWhen: (previous, current) =>
              previous.incomingInvite == null && current.incomingInvite != null,
          listener: (context, _) {
            // The invite modal lives in the menu and expires, so a player
            // reading the rules is brought back to answer it.
            final router = GoRouter.of(context);
            if (router.state.matchedLocation == AppRoutes.rules) {
              router.go(AppRoutes.menu);
            }
          },
        ),
        BlocListener<MenuBloc, MenuState>(
          listenWhen: (previous, current) =>
              previous.status != current.status &&
              current.status == MenuStatus.exited,
          listener: (context, _) {
            if (!kIsWeb) {
              unawaited(SystemNavigator.pop());
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.bgRoomDeep,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: GameWidget<MainMenuBackdropGame>(game: _backdropGame),
            ),
            const _MainMenuHudShell(),
            const MenuOverlays(),
          ],
        ),
      ),
    );
  }
}

class _MainMenuHudShell extends StatelessWidget {
  const _MainMenuHudShell();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final formFactor = formFactorForWidth(constraints.maxWidth);
          return Column(
            children: [
              MenuTopHudBar(formFactor: formFactor),
              Expanded(child: MenuCenterPanel(formFactor: formFactor)),
              MenuBottomStatusBar(formFactor: formFactor),
            ],
          );
        },
      ),
    );
  }
}
