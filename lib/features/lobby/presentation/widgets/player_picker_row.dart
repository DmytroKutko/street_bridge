import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/lobby_player_row.dart';

/// Single player result row inside `PlayerPickerDropdown` showing live
/// availability (`Online` clickable, `In Table` / `Offline` disabled).
class PlayerPickerRow extends StatelessWidget {
  const PlayerPickerRow({
    required this.player,
    required this.canInvite,
    required this.onTap,
    super.key,
  });

  final PlayerSearchResult player;
  final bool canInvite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (dotKind, statusLabel, statusColor) = switch (player.availability) {
      PlayerAvailability.online => (
        StatusDotKind.online,
        'common.status.online'.tr(),
        AppColors.statusOnline,
      ),
      PlayerAvailability.inTable => (
        StatusDotKind.busy,
        'common.status.busy'.tr(),
        AppColors.statusError,
      ),
      PlayerAvailability.offline => (
        StatusDotKind.offline,
        'common.status.offline'.tr(),
        AppColors.textMuted,
      ),
    };

    final rowId = 'lobby_player_row_${player.guestCode}';

    return Semantics(
      identifier: rowId,
      button: canInvite,
      enabled: canInvite,
      label: '${player.displayName} $statusLabel',
      onTap: canInvite ? onTap : null,
      excludeSemantics: true,
      child: KeyedSubtree(
        key: ValueKey<String>(rowId),
        child: InkWell(
          onTap: canInvite ? onTap : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: canInvite ? AppColors.surfaceModalRow : AppColors.bgIcon,
              border: Border.all(
                color: canInvite
                    ? AppColors.borderHud
                    : AppColors.textMuted.withValues(alpha: 0.35),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  PlayerStatusDot(kind: dotKind, size: 9),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          player.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.gameHud(
                            fontSize: 14,
                            color: canInvite
                                ? AppColors.textLight
                                : AppColors.textMuted,
                          ),
                        ),
                        Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body(
                            fontSize: 11,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  LobbyRoleBadge(
                    label: canInvite
                        ? 'lobby.add_player'.tr()
                        : statusLabel.toUpperCase(),
                    borderColor: canInvite
                        ? AppColors.accentNeonCyan
                        : AppColors.textMuted.withValues(alpha: 0.5),
                    textColor: canInvite
                        ? AppColors.textLight
                        : AppColors.textMuted,
                    backgroundColor: canInvite
                        ? AppColors.surfaceButton
                        : AppColors.bgPanelDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
