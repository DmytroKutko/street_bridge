import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

export 'lobby_pending_invite_row.dart';

/// Compact crisp role/status badge used inside lobby player rows and headers.
class LobbyRoleBadge extends StatelessWidget {
  const LobbyRoleBadge({
    required this.label,
    this.borderColor = AppColors.borderHud,
    this.textColor = AppColors.textPrimary,
    this.backgroundColor = AppColors.surfaceHud,
    super.key,
  });

  final String label;
  final Color borderColor;
  final Color textColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.mono(fontSize: 11, color: textColor),
        ),
      ),
    );
  }
}

/// Renders a single seated player row inside host or guest lobby modals.
class LobbyPlayerRow extends StatelessWidget {
  const LobbyPlayerRow({
    required this.player,
    required this.isCurrentUser,
    this.canKick = false,
    this.showReadyBadge = false,
    this.isBusy = false,
    this.onKick,
    super.key,
  });

  final SeatedPlayer player;
  final bool isCurrentUser;
  final bool canKick;
  final bool showReadyBadge;
  final bool isBusy;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    // A bot seat is never the signed-in player, whatever the caller passed.
    final isSelf = isCurrentUser && !player.isBot;
    final highlightBorder = isSelf && !player.isHost;
    final borderColor = highlightBorder
        ? AppColors.accentNeonCyan
        : AppColors.borderHud;

    final row = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.all(
          color: borderColor,
          width: highlightBorder ? 1.8 : 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (player.isBot)
              BotIcon(semanticsLabel: 'lobby.bot_label'.tr())
            else
              PlayerStatusDot(
                kind: player.isConnected
                    ? StatusDotKind.online
                    : StatusDotKind.warning,
                size: 9,
              ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                player.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.gameHud(
                  fontSize: 15,
                  color: player.isHost || isSelf
                      ? AppColors.textLight
                      : AppColors.accentTextCyan,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            if (isSelf) ...[
              LobbyRoleBadge(
                label: 'lobby.you_badge'.tr(),
                borderColor: highlightBorder
                    ? AppColors.accentNeonCyan
                    : AppColors.borderHud,
                textColor: AppColors.textLight,
              ),
              if (player.isHost) const SizedBox(width: AppSpacing.xs),
            ],
            _LobbyRowTrailing(
              player: player,
              isSelf: isSelf,
              canKick: canKick,
              showReadyBadge: showReadyBadge,
              isBusy: isBusy,
              onKick: onKick,
            ),
          ],
        ),
      ),
    );
    if (!player.isBot) return row;
    return Semantics(
      identifier: 'lobby_bot_row_${player.seatIndex}',
      container: true,
      child: row,
    );
  }
}

/// Trailing host badge, `Kick` / `Remove` action, or read-only status badge.
class _LobbyRowTrailing extends StatelessWidget {
  const _LobbyRowTrailing({
    required this.player,
    required this.isSelf,
    required this.canKick,
    required this.showReadyBadge,
    required this.isBusy,
    required this.onKick,
  });

  final SeatedPlayer player;
  final bool isSelf;
  final bool canKick;
  final bool showReadyBadge;
  final bool isBusy;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    if (player.isHost) {
      return LobbyRoleBadge(
        label: 'lobby.host_badge'.tr(),
        borderColor: AppColors.accentNeonCyan,
      );
    }
    if (canKick) {
      return PixelButton(
        label: (player.isBot ? 'lobby.remove_bot' : 'lobby.kick').tr(),
        semanticsId: 'lobby_kick_player_${player.seatIndex}',
        variant: PixelButtonVariant.danger,
        compact: true,
        height: 32,
        fontSize: 13,
        onPressed: isBusy ? null : onKick,
      );
    }
    if (player.isBot) {
      return LobbyRoleBadge(label: 'lobby.bot_label'.tr().toUpperCase());
    }
    if (showReadyBadge && !isSelf) {
      return LobbyRoleBadge(
        label: 'common.status.online'.tr().toUpperCase(),
        borderColor: AppColors.statusOnline,
        textColor: AppColors.statusOnline,
      );
    }
    return const SizedBox.shrink();
  }
}
