import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Top-left Midnight Club HUD badge displaying the Tabler guest avatar SVG
/// and the player's `Guest_XXXX` display name.
class GuestAvatarPill extends StatelessWidget {
  const GuestAvatarPill({
    required this.displayName,
    this.semanticsId = 'menu_guest_pill',
    this.compact = false,
    this.onTap,
    super.key,
  });

  final String displayName;
  final String semanticsId;
  final bool compact;

  /// Makes the pill a button (guest → Account screen, registered → Options).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final avatarSize = compact ? 28.0 : 34.0;
    final fontSize = compact ? 14.0 : 17.0;

    return Semantics(
      identifier: semanticsId,
      label: displayName,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: MouseRegion(
          cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
          child: DecoratedBox(
            key: ValueKey<String>(semanticsId),
            decoration: const ShapeDecoration(
              color: AppColors.surfaceHud,
              shape: PixelNotchedBorder(
                borderColor: AppColors.borderHud,
                strokeWidth: AppSpacing.pixelStrokeSm,
                notchSize: AppSpacing.pixelNotchSm,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
                vertical: compact ? 6 : 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceAvatarBg,
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColors.borderHud, width: 1.5),
                      ),
                    ),
                    child: SizedBox(
                      width: avatarSize,
                      height: avatarSize,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Assets.icons.iconGuestAvatar.svg(
                          colorFilter: const ColorFilter.mode(
                            AppColors.accentTextCyan,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    displayName,
                    style: AppTypography.gameHud(fontSize: fontSize),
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
