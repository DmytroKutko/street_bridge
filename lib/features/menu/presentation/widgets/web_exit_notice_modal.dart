import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';

/// Notice displayed on Flutter Web after the player signs out via Exit,
/// since browsers do not support `SystemNavigator.pop()`.
class WebExitNoticeModal extends StatelessWidget {
  const WebExitNoticeModal({super.key});

  @override
  Widget build(BuildContext context) {
    return PixelModalBackdrop(
      maxWidth: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'common.app_name'.tr().toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTypography.modalTitle(),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'main_menu.web_exit_notice'.tr(),
            textAlign: TextAlign.center,
            style: AppTypography.body(color: AppColors.textLight),
          ),
        ],
      ),
    );
  }
}
