import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/localization/failure_message.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/lobby_player_row.dart';

/// Midnight Club guest lobby modal matching `design/screens/game_table/guest_lobby_modal.png`.
///
/// Displays the read-only seated player roster, open seat placeholders,
/// waiting-for-host status strip, and `Leave Table` action button.
class GuestLobbyModal extends StatelessWidget {
  const GuestLobbyModal({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LobbyBloc, LobbyState>(
      builder: (context, state) {
        final lobby = state.lobby;
        if (lobby == null) {
          return const SizedBox.shrink();
        }
        final openSeats = (lobby.maxPlayers - lobby.players.length).clamp(0, 3);
        return PixelModalBackdrop(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _GuestLobbyHeader(lobby: lobby),
              const Divider(height: AppSpacing.lg, color: AppColors.borderHud),
              for (final player in lobby.players) ...[
                LobbyPlayerRow(
                  player: player,
                  isCurrentUser: player.userId == state.currentUserId,
                  showReadyBadge: true,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              for (var i = 0; i < openSeats; i++) ...[
                _OpenSeatPlaceholder(seatNumber: lobby.players.length + i + 1),
                const SizedBox(height: AppSpacing.xs),
              ],
              const SizedBox(height: AppSpacing.xs),
              const _WaitingForHostBanner(),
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
              const SizedBox(height: AppSpacing.md),
              Center(
                child: PixelButton(
                  label: 'lobby.leave_table'.tr(),
                  semanticsId: 'lobby_leave_table_button',
                  height: 46,
                  fontSize: 16,
                  isLoading: state.isSubmittingAction,
                  onPressed: state.isSubmittingAction
                      ? null
                      : () => context.read<LobbyBloc>().add(
                          const LeaveTableRequested(),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GuestLobbyHeader extends StatelessWidget {
  const _GuestLobbyHeader({required this.lobby});

  final TableLobby lobby;

  @override
  Widget build(BuildContext context) {
    final seatedBadge = 'lobby.seated_count'.tr(
      namedArgs: {
        'count': '${lobby.players.length}',
        'max': '${lobby.maxPlayers}',
      },
    );
    return Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'lobby.title'.tr().toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.modalTitle(),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        LobbyRoleBadge(label: seatedBadge),
      ],
    );
  }
}

class _OpenSeatPlaceholder extends StatelessWidget {
  const _OpenSeatPlaceholder({required this.seatNumber});

  final int seatNumber;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgIcon,
        border: Border.all(color: AppColors.borderHud.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          'lobby.seat_pending'.tr(namedArgs: {'number': '$seatNumber'}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.body(fontSize: 13, color: AppColors.textMuted),
        ),
      ),
    );
  }
}

class _WaitingForHostBanner extends StatelessWidget {
  const _WaitingForHostBanner();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceHud,
        border: Border.all(color: AppColors.borderHud),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            const PlayerStatusDot(kind: StatusDotKind.online, size: 8),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'lobby.waiting_for_host'.tr(),
                style: AppTypography.gameStatus(
                  color: AppColors.accentTextCyan,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
