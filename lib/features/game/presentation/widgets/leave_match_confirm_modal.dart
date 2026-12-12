import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';

/// Confirmation dialog before leaving or closing an active match.
class LeaveMatchConfirmModal extends StatelessWidget {
  const LeaveMatchConfirmModal({required this.isHost, super.key});

  final bool isHost;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: PixelModalBackdrop(
        maxWidth: 400,
        borderColor: AppColors.statusError,
        onDismiss: () => Navigator.of(context).pop(false),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'game.leave_confirm_title'.tr(),
              style: AppTypography.modalTitle(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              (isHost
                      ? 'game.leave_confirm_body_host'
                      : 'game.leave_confirm_body_guest')
                  .tr(),
              style: AppTypography.body(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    label: 'common.actions.cancel'.tr(),
                    height: 44,
                    fontSize: 15,
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PixelButton(
                    label: 'common.actions.leave'.tr(),
                    variant: PixelButtonVariant.danger,
                    height: 44,
                    fontSize: 15,
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
