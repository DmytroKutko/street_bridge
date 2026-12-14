import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_bloc.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_event.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/widgets/active_match_hud.dart';
import 'package:street_bridge/features/game/presentation/widgets/input_rejection_hint.dart';
import 'package:street_bridge/features/game/presentation/widgets/jack_suit_picker_modal.dart';
import 'package:street_bridge/features/game/presentation/widgets/match_finished_overlay.dart';
import 'package:street_bridge/features/game/presentation/widgets/paused_match_overlay.dart';
import 'package:street_bridge/features/game/presentation/widgets/round_summary_banner.dart';
import 'package:street_bridge/features/game/presentation/widgets/table_load_error_overlay.dart';
import 'package:street_bridge/features/game/presentation/widgets/unstable_network_banner.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/guest_lobby_modal.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/host_lobby_modal.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';

/// Unified overlay switcher rendering the appropriate Flutter UI layer
/// (Lobby, Active Match HUD, Jack Suit Picker, Paused, or Match Finished)
/// above the persistent Flame `StreetBridgeGame` canvas.
class GameTableOverlays extends StatelessWidget {
  const GameTableOverlays({
    required this.lobbyState,
    required this.gameState,
    required this.hasActiveMatch,
    required this.onRetryLobby,
    required this.onBackToMenu,
    super.key,
  });

  final LobbyState lobbyState;
  final GameState gameState;
  final bool hasActiveMatch;
  final VoidCallback onRetryLobby;
  final VoidCallback onBackToMenu;

  @override
  Widget build(BuildContext context) {
    final lobby = lobbyState.lobby;
    final showLobby =
        !hasActiveMatch || gameState.status == GameStatus.abortedToLobby;

    if (showLobby) {
      if (lobby == null) {
        return lobbyState.status == LobbyStatus.failure
            ? TableLoadErrorOverlay(
                onRetry: onRetryLobby,
                onBackToMenu: onBackToMenu,
              )
            : const _TableLoadingOverlay();
      }
      return lobbyState.isHost
          ? const HostLobbyModal()
          : const GuestLobbyModal();
    }

    final mpView = gameState.playerView;
    if (mpView == null) {
      return gameState.status == GameStatus.failure
          ? TableLoadErrorOverlay(
              onRetry: () =>
                  context.read<GameBloc>().add(const GameRetryRequested()),
              onBackToMenu: onBackToMenu,
            )
          : const _TableLoadingOverlay();
    }

    final gameBloc = context.read<GameBloc>();
    final lobbyBloc = context.read<LobbyBloc>();
    final sfxEnabled = context.select<SettingsBloc, bool>(
      (bloc) => bloc.state.sfxEnabled,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        ActiveMatchHud(
          gameState: gameState,
          sfxEnabled: sfxEnabled,
          onToggleSfx: () => context.read<SettingsBloc>().add(
            ToggleSfxRequested(enabled: !sfxEnabled),
          ),
          onLeaveConfirmed: () => lobbyBloc.add(
            mpView.isViewerHost
                ? const CloseTableRequested()
                : const LeaveTableRequested(),
          ),
          onPlayTurn: () => gameBloc.add(const CommitTurnRequested()),
          onClearDraft: () => gameBloc.add(const ClearDraftTapped()),
          onDrawCard: () => gameBloc.add(const DrawCardRequested()),
          onPassTurn: () => gameBloc.add(const PassTurnRequested()),
          onDiscardTapped: () => gameBloc.add(const LastMoveToggled()),
          onLastMoveExpired: () => gameBloc.add(const LastMoveHidden()),
        ),
        if (gameState.isNetworkUnstable) const UnstableNetworkBanner(),
        if (gameState.inputRejection != null)
          InputRejectionHint(
            reason: gameState.inputRejection!,
            onExpired: () => gameBloc.add(const InputRejectionCleared()),
          ),
        if (gameState.roundSummary != null &&
            gameState.status != GameStatus.finished)
          RoundSummaryBanner(
            summary: gameState.roundSummary!,
            players: mpView.view.players,
            confirmedSeatIndices:
                mpView.view.roundContinue?.confirmedSeatIndices ??
                const <int>[],
            hasConfirmed: gameState.hasConfirmedRoundContinue,
            isConfirming: gameState.isConfirmingRoundContinue,
            remainingSeconds: gameState.roundContinueRemainingSeconds,
            onContinue: () => gameBloc.add(const RoundContinueRequested()),
          ),
        if (gameState.pendingSuitPicker)
          JackSuitPickerModal(
            onSuitSelected: (suit) => gameBloc.add(JackSuitSelected(suit)),
            onDismiss: () => gameBloc.add(const JackSuitPickerDismissed()),
          ),
        if (gameState.status == GameStatus.paused && mpView.pauseState != null)
          PausedMatchOverlay(
            pauseState: mpView.pauseState,
            remainingSeconds: gameState.pauseRemainingSeconds,
            isSubmitting: gameState.isSubmittingMove,
            onEndGameNow: () => gameBloc.add(const AbortMatchRequested()),
          ),
        if (gameState.status == GameStatus.finished)
          MatchFinishedOverlay(
            playerView: mpView,
            isSubmitting: lobbyState.isSubmittingAction,
            onPlayAgain: () => lobbyBloc.add(const PlayAgainRequested()),
            onCloseTable: () => lobbyBloc.add(const CloseTableRequested()),
            onLeaveTable: () => lobbyBloc.add(const LeaveTableRequested()),
            onKickPlayer: (uid) => lobbyBloc.add(KickPlayerRequested(uid)),
          ),
      ],
    );
  }
}

class _TableLoadingOverlay extends StatelessWidget {
  const _TableLoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.overlayScrim,
      child: Center(
        child: PixelPanel(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.accentNeonCyan,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                'common.status.connecting'.tr(),
                style: AppTypography.gameHud(color: AppColors.textLight),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
