import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_bloc.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_event.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/flame/street_bridge_game.dart';
import 'package:street_bridge/features/game/presentation/widgets/game_table_overlays.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Unified Game Table screen (`/table/:tableId`) hosting a single persistent
/// Flame [StreetBridgeGame] canvas beneath Lobby, Active Match, Paused, and
/// Match Finished Flutter overlays.
class GameTableScreen extends StatefulWidget {
  const GameTableScreen({
    required this.tableId,
    required this.audioService,
    super.key,
  });

  final String tableId;
  final AudioService audioService;

  @override
  State<GameTableScreen> createState() => _GameTableScreenState();
}

class _GameTableScreenState extends State<GameTableScreen> {
  late final StreetBridgeGame _game;
  String? _activeMatchId;
  bool _navigatedAway = false;

  @override
  void initState() {
    super.initState();
    _game = StreetBridgeGame(
      audioService: widget.audioService,
      onCardTapped: (card) {
        if (!mounted) return;
        context.read<GameBloc>().add(CardTapped(card));
      },
      onDrawDeckTapped: () {
        if (!mounted) return;
        context.read<GameBloc>().add(const DrawCardRequested());
      },
    );
    unawaited(_setWakelock(enabled: true));
  }

  @override
  void dispose() {
    unawaited(_setWakelock(enabled: false));
    super.dispose();
  }

  Future<void> _setWakelock({required bool enabled}) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } on Object {
      // Wakelock is optional on headless/test runners.
    }
  }

  void _startMatchIfNeeded(String? matchId) {
    if (matchId == null || matchId.isEmpty || matchId == _activeMatchId) {
      return;
    }
    setState(() => _activeMatchId = matchId);
    context.read<GameBloc>().add(
      GameStarted(tableId: widget.tableId, matchId: matchId),
    );
  }

  void _navigateToMenu({String? toast}) {
    if (_navigatedAway || !mounted) return;
    _navigatedAway = true;
    context.go(AppRoutes.menu, extra: toast);
  }

  void _onLobbyStateChanged(BuildContext context, LobbyState state) {
    final lobby = state.lobby;
    if (lobby != null) {
      _game.setLobbyPlayerCount(lobby.players.length);
    }
    if (state.wasKicked) {
      _navigateToMenu(toast: 'invite.kicked_toast'.tr());
      return;
    }
    if (state.status == LobbyStatus.closed) {
      final toast = switch (state.closedReason) {
        'host_disconnected' => 'main_menu.host_disconnected_notice'.tr(),
        'host_closed' || 'host_left' => 'main_menu.table_closed_notice'.tr(),
        _ => null,
      };
      _navigateToMenu(toast: toast);
      return;
    }
    if (state.declinedByDisplayName != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'invite.declined_toast'.tr(
              namedArgs: {'player': state.declinedByDisplayName!},
            ),
          ),
        ),
      );
    }

    final candidateMatchId =
        state.startedMatchId ??
        ((lobby != null &&
                (lobby.status == TableStatus.playing ||
                    lobby.status == TableStatus.matchFinished))
            ? lobby.activeMatchId
            : null);
    if (candidateMatchId != null) {
      _startMatchIfNeeded(candidateMatchId);
    }
  }

  void _onGameStateChanged(BuildContext context, GameState state) {
    _game.syncState(state);

    if (state.nextMatchId != null && state.nextMatchId != _activeMatchId) {
      _startMatchIfNeeded(state.nextMatchId);
      return;
    }

    if (state.status == GameStatus.tableClosed) {
      _navigateToMenu(toast: tableClosedToastKey(state.abortedReason).tr());
      return;
    }

    if (state.status == GameStatus.abortedToLobby) {
      final myUid = context.read<LobbyBloc>().state.currentUserId;
      if (myUid != null && state.removedUserIds.contains(myUid)) {
        _navigateToMenu(toast: 'pause.returned_to_lobby_toast'.tr());
        return;
      }
      if (_activeMatchId != null) {
        setState(() => _activeMatchId = null);
        // The lobby update may have been missed while disconnected.
        context.read<LobbyBloc>().add(LobbySubscribed(tableId: widget.tableId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('pause.returned_to_lobby_toast'.tr())),
        );
      }
    }

    if (state.toastMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(state.toastMessage!)));
      context.read<GameBloc>().add(const ToastCleared());
    }

    final rejection = state.inputRejection;
    if (rejection != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(milliseconds: 1500),
            content: Semantics(
              identifier: 'game_input_hint',
              child: Text(inputRejectionKey(rejection).tr()),
            ),
          ),
        );
      context.read<GameBloc>().add(const InputRejectionCleared());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgRoomDeep,
      body: MultiBlocListener(
        listeners: [
          BlocListener<LobbyBloc, LobbyState>(listener: _onLobbyStateChanged),
          BlocListener<GameBloc, GameState>(listener: _onGameStateChanged),
        ],
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget<StreetBridgeGame>(game: _game),
            BlocBuilder<LobbyBloc, LobbyState>(
              builder: (context, lobbyState) {
                return BlocBuilder<GameBloc, GameState>(
                  builder: (context, gameState) {
                    return GameTableOverlays(
                      lobbyState: lobbyState,
                      gameState: gameState,
                      hasActiveMatch: _activeMatchId != null,
                      onRetryLobby: () => context.read<LobbyBloc>().add(
                        LobbySubscribed(tableId: widget.tableId),
                      ),
                      onBackToMenu: _navigateToMenu,
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Translation key for the Main Menu toast after `table_closed` mid-match:
/// a deliberate close/leave by the host must not read as a disconnect.
@visibleForTesting
String tableClosedToastKey(String? reason) => switch (reason) {
  'host_closed' || 'host_left' => 'main_menu.table_closed_notice',
  _ => 'pause.host_closed_toast',
};
