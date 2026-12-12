import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

/// Renders an amber-outlined pending invitation row with host `Cancel` button.
class LobbyPendingInviteRow extends StatelessWidget {
  const LobbyPendingInviteRow({
    required this.invite,
    required this.isBusy,
    required this.onCancel,
    super.key,
  });

  final TableInvite invite;
  final bool isBusy;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.all(color: AppColors.statusWarning, width: 1.4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            const PlayerStatusDot(kind: StatusDotKind.warning, size: 9),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    invite.inviteeDisplayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.gameHud(
                      fontSize: 15,
                      color: AppColors.textLight,
                    ),
                  ),
                  Text(
                    'lobby.pending'.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(
                      fontSize: 12,
                      color: AppColors.statusWarning,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            PixelButton(
              label: 'common.actions.cancel'.tr(),
              semanticsId: 'lobby_cancel_invite_${invite.inviteId}',
              compact: true,
              height: 32,
              fontSize: 13,
              onPressed: isBusy ? null : onCancel,
            ),
          ],
        ),
      ),
    );
  }
}
