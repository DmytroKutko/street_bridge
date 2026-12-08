import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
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
    final highlightBorder = isCurrentUser && !player.isHost;
    final borderColor = highlightBorder
        ? AppColors.accentNeonCyan
        : AppColors.borderHud;

    return DecoratedBox(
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
                  color: player.isHost || isCurrentUser
                      ? AppColors.textLight
                      : AppColors.accentTextCyan,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            if (isCurrentUser) ...[
              LobbyRoleBadge(
                label: 'lobby.you_badge'.tr(),
                borderColor: highlightBorder
                    ? AppColors.accentNeonCyan
                    : AppColors.borderHud,
                textColor: AppColors.textLight,
              ),
              if (player.isHost) const SizedBox(width: AppSpacing.xs),
            ],
            if (player.isHost)
              LobbyRoleBadge(
                label: 'lobby.host_badge'.tr(),
                borderColor: AppColors.accentNeonCyan,
              )
            else if (canKick)
              PixelButton(
                label: 'lobby.kick'.tr(),
                semanticsId: 'lobby_kick_player_${player.seatIndex}',
                variant: PixelButtonVariant.danger,
                compact: true,
                height: 32,
                fontSize: 13,
                onPressed: isBusy ? null : onKick,
              )
            else if (showReadyBadge && !isCurrentUser)
              LobbyRoleBadge(
                label: 'common.status.online'.tr().toUpperCase(),
                borderColor: AppColors.statusOnline,
                textColor: AppColors.statusOnline,
              ),
          ],
        ),
      ),
    );
  }
}
