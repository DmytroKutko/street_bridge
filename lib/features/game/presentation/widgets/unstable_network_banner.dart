import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';

/// Non-blocking amber top strip shown during brief `< 15s` unstable network drops.
class UnstableNetworkBanner extends StatelessWidget {
  const UnstableNetworkBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        bottom: false,
        child: IgnorePointer(
          child: SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.bgPanelDark.withValues(alpha: 0.94),
                border: const Border(
                  bottom: BorderSide(color: AppColors.statusWarning, width: 2),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const PlayerStatusDot(kind: StatusDotKind.warning, size: 8),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'game.connection_unstable'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.gameStatus(
                          fontSize: 12.5,
                          color: AppColors.statusWarning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
