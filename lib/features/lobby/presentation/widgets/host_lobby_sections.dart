import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/lobby_player_row.dart';

/// Header section of `HostLobbyModal` showing title, host badge, and seat count.
class HostLobbyHeader extends StatelessWidget {
  const HostLobbyHeader({required this.lobby, super.key});

  final TableLobby lobby;

  @override
  Widget build(BuildContext context) {
    final seatedBadge = 'lobby.seated_count'.tr(
      namedArgs: {
        'count': '${lobby.players.length}',
        'max': '${lobby.maxPlayers}',
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'lobby.title'.tr().toUpperCase(),
                  maxLines: 1,
                  style: AppTypography.modalTitle(),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            LobbyRoleBadge(
              label: 'lobby.host_badge'.tr(),
              borderColor: AppColors.accentNeonCyan,
            ),
            const SizedBox(width: AppSpacing.xs),
            LobbyRoleBadge(label: seatedBadge),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'lobby.min_players_hint'.tr(),
          style: AppTypography.body(fontSize: 13),
        ),
      ],
    );
  }
}

/// Progressive `Add Player` button (`lobby_add_player_slot_<1..3>`).
class AddPlayerSlotButton extends StatelessWidget {
  const AddPlayerSlotButton({
    required this.slotIndex,
    required this.maxPlayers,
    required this.isOpen,
    required this.isDisabled,
    required this.onTap,
    super.key,
  });

  final int slotIndex;
  final int maxPlayers;
  final bool isOpen;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = '+ ${'lobby.add_player'.tr()} (${slotIndex + 1}/$maxPlayers)';
    return PixelButton(
      label: label,
      semanticsId: 'lobby_add_player_slot_$slotIndex',
      variant: isOpen
          ? PixelButtonVariant.primary
          : PixelButtonVariant.secondary,
      height: 46,
      fontSize: 16,
      expand: true,
      onPressed: isDisabled ? null : onTap,
    );
  }
}

/// Footer actions for `HostLobbyModal` (`Close Table` + `Start Game`).
class HostLobbyFooter extends StatelessWidget {
  const HostLobbyFooter({
    required this.canStart,
    required this.isSubmitting,
    required this.onCloseTable,
    required this.onStartMatch,
    super.key,
  });

  final bool canStart;
  final bool isSubmitting;
  final VoidCallback onCloseTable;
  final VoidCallback onStartMatch;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: PixelButton(
            label: 'lobby.close_table'.tr(),
            semanticsId: 'lobby_close_table_button',
            variant: PixelButtonVariant.danger,
            height: 48,
            fontSize: 16,
            expand: true,
            onPressed: isSubmitting ? null : onCloseTable,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: PixelButton(
            label: 'lobby.start_game'.tr(),
            semanticsId: 'lobby_start_game_button',
            variant: PixelButtonVariant.primary,
            height: 48,
            fontSize: 16,
            expand: true,
            isLoading: isSubmitting,
            onPressed: canStart ? onStartMatch : null,
          ),
        ),
      ],
    );
  }
}
