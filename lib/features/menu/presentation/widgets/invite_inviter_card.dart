import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Midnight Navy inviter profile card inside `IncomingInviteModal`.
class InviteInviterCard extends StatelessWidget {
  const InviteInviterCard({required this.hostName, super.key});

  final String hostName;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.fromBorderSide(
          BorderSide(color: AppColors.borderHud, width: 1.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surfaceAvatarBg,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.borderHud, width: 1.5),
                ),
              ),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Assets.icons.iconGuestAvatar.svg(
                    colorFilter: const ColorFilter.mode(
                      AppColors.accentTextCyan,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const PlayerStatusDot(
                        kind: StatusDotKind.online,
                        size: 8,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          hostName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.gameHud(
                            fontSize: 17,
                            color: AppColors.textLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'invite.body'.tr(namedArgs: {'host': hostName}),
                    style: AppTypography.body(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
