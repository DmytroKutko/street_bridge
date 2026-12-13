import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';

/// One-time "You played N matches as a guest. Add them to your account?".
class GuestImportDialog extends StatelessWidget {
  const GuestImportDialog({
    required this.matchCount,
    required this.onDecided,
    super.key,
  });

  final int matchCount;
  final ValueChanged<bool> onDecided;

  @override
  Widget build(BuildContext context) {
    return PixelModalBackdrop(
      maxWidth: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'account.import.title'.tr(),
            textAlign: TextAlign.center,
            style: AppTypography.modalTitle(),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'account.import.body'.tr(namedArgs: {'count': '$matchCount'}),
            textAlign: TextAlign.center,
            style: AppTypography.body(),
          ),
          const SizedBox(height: AppSpacing.lg),
          PixelButton(
            semanticsId: 'guest_import_yes_button',
            label: 'account.import.yes'.tr(),
            variant: PixelButtonVariant.primary,
            expand: true,
            height: 48,
            fontSize: 18,
            onPressed: () => onDecided(true),
          ),
          const SizedBox(height: AppSpacing.sm),
          PixelButton(
            semanticsId: 'guest_import_no_button',
            label: 'account.import.no'.tr(),
            expand: true,
            height: 48,
            fontSize: 18,
            onPressed: () => onDecided(false),
          ),
        ],
      ),
    );
  }
}
