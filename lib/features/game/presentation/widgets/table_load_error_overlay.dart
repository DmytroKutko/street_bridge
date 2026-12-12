import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';

/// Shown instead of the endless "Connecting…" panel when the first lobby or
/// match load failed, so the player can retry or leave the table route.
class TableLoadErrorOverlay extends StatelessWidget {
  const TableLoadErrorOverlay({
    required this.onRetry,
    required this.onBackToMenu,
    super.key,
  });

  final VoidCallback onRetry;
  final VoidCallback onBackToMenu;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.overlayScrim,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: PixelPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'common.errors.table_load'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTypography.gameHud(color: AppColors.textLight),
                ),
                const SizedBox(height: AppSpacing.lg),
                PixelButton(
                  label: 'common.actions.retry'.tr(),
                  semanticsId: 'table_load_retry_button',
                  variant: PixelButtonVariant.primary,
                  expand: true,
                  onPressed: onRetry,
                ),
                const SizedBox(height: AppSpacing.sm),
                PixelButton(
                  label: 'common.actions.back_to_menu'.tr(),
                  semanticsId: 'table_load_back_to_menu_button',
                  expand: true,
                  onPressed: onBackToMenu,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
