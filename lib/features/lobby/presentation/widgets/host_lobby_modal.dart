import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/localization/failure_message.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/host_lobby_sections.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/lobby_player_row.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/player_picker_dropdown.dart';

/// Midnight Club host lobby modal matching `design/screens/game_table/host_lobby_modal.png`.
class HostLobbyModal extends StatelessWidget {
  const HostLobbyModal({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LobbyBloc, LobbyState>(
      builder: (context, state) {
        final lobby = state.lobby;
        if (lobby == null) {
          return const SizedBox.shrink();
        }
        final occupiedUserIds = <String>{
          for (final player in lobby.players) player.userId,
          for (final invite in lobby.activePendingInvites) invite.inviteeUserId,
        };

        return ColoredBox(
          color: AppColors.overlayScrim,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final showSideBySide =
                    constraints.maxWidth >= 820 && state.isPickerOpen;
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: _HostLobbyResponsiveBody(
                      state: state,
                      lobby: lobby,
                      occupiedUserIds: occupiedUserIds,
                      showSideBySide: showSideBySide,
                    ),
                  ),
                );
              },
            ),
          ),
        ).animate().fadeIn(duration: 180.ms, curve: Curves.easeOut);
      },
    );
  }
}

class _HostLobbyResponsiveBody extends StatelessWidget {
  const _HostLobbyResponsiveBody({
    required this.state,
    required this.lobby,
    required this.occupiedUserIds,
    required this.showSideBySide,
  });

  final LobbyState state;
  final TableLobby lobby;
  final Set<String> occupiedUserIds;
  final bool showSideBySide;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LobbyBloc>();
    final picker = PlayerPickerDropdown(
      searchResults: state.searchResults,
      isSearching: state.isSearching,
      isSubmitting: state.isSubmittingAction,
      occupiedUserIds: occupiedUserIds,
      onDigitsChanged: (digits) => bloc.add(SearchDigitsChanged(digits)),
      onSelectPlayer: (uid) => bloc.add(InvitePlayerRequested(uid)),
      canAddBot: lobby.openInviteSlotCount > 0 && !state.isSubmittingAction,
      onAddBot: () => bloc.add(const AddBotRequested()),
    );

    final mainPanel = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: _HostLobbyPanel(
        state: state,
        lobby: lobby,
        inlinePicker: !showSideBySide && state.isPickerOpen ? picker : null,
      ),
    );

    if (!showSideBySide) {
      return mainPanel;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mainPanel,
        const SizedBox(
          width: AppSpacing.md,
          child: Divider(color: AppColors.accentNeonCyan, thickness: 2),
        ),
        SizedBox(width: 330, child: picker),
      ],
    );
  }
}

class _HostLobbyPanel extends StatelessWidget {
  const _HostLobbyPanel({
    required this.state,
    required this.lobby,
    this.inlinePicker,
  });

  final LobbyState state;
  final TableLobby lobby;
  final Widget? inlinePicker;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LobbyBloc>();
    final pendingInvites = lobby.activePendingInvites;
    final nextSlot = lobby.nextAddPlayerSlotIndex;

    return PixelPanel(
      borderColor: AppColors.accentNeonCyan,
      glowColor: AppColors.accentNeonCyan.withValues(alpha: 0.3),
      glowBlurSigma: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          HostLobbyHeader(lobby: lobby),
          const Divider(height: AppSpacing.lg, color: AppColors.borderHud),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final player in lobby.players) ...[
                  LobbyPlayerRow(
                    player: player,
                    isCurrentUser: player.userId == state.currentUserId,
                    canKick: !player.isHost,
                    isBusy: state.isSubmittingAction,
                    onKick: () => bloc.add(KickPlayerRequested(player.userId)),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                for (final invite in pendingInvites) ...[
                  LobbyPendingInviteRow(
                    invite: invite,
                    isBusy: state.isSubmittingAction,
                    onCancel: () =>
                        bloc.add(CancelInviteRequested(invite.inviteId)),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                if (nextSlot != null)
                  AddPlayerSlotButton(
                    slotIndex: nextSlot,
                    maxPlayers: lobby.maxPlayers,
                    isOpen: state.isPickerOpen,
                    isDisabled: state.isSubmittingAction,
                    onTap: () => bloc.add(const PickerToggled()),
                  ),
                if (inlinePicker != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  inlinePicker!,
                ],
              ],
            ),
          ),
          if (state.failure != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              failureMessage(state.failure),
              style: AppTypography.body(
                fontSize: 12,
                color: AppColors.statusError,
              ),
            ),
          ],
          const Divider(height: AppSpacing.lg, color: AppColors.borderHud),
          HostLobbyFooter(
            canStart: lobby.canStartMatch && !state.isSubmittingAction,
            isSubmitting: state.isSubmittingAction,
            onCloseTable: () => bloc.add(const CloseTableRequested()),
            onStartMatch: () => bloc.add(const StartMatchRequested()),
          ),
        ],
      ),
    );
  }
}
