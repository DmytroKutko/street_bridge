import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';

/// Shows the one-time "Playing with bots" notice and resolves when closed.
Future<void> showBotsNoticeDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (_) => const BotsNoticeDialog(),
  );
}

/// Informs the host (once per device) that bot matches skip the rating but
/// still land in match history (`bots_notice_dialog`).
class BotsNoticeDialog extends StatelessWidget {
  const BotsNoticeDialog({super.key});

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();
    return Semantics(
      identifier: 'bots_notice_dialog',
      container: true,
      child: Material(
        type: MaterialType.transparency,
        child: PixelModalBackdrop(
          maxWidth: 400,
          onDismiss: close,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BotIcon(semanticsLabel: 'lobby.bot_label'.tr(), size: 32),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'lobby.bots_notice.title'.tr(),
                style: AppTypography.modalTitle(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'lobby.bots_notice.body'.tr(),
                style: AppTypography.body(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              PixelButton(
                label: 'lobby.bots_notice.ok'.tr(),
                semanticsId: 'bots_notice_ok_button',
                variant: PixelButtonVariant.primary,
                height: 44,
                fontSize: 15,
                expand: true,
                onPressed: close,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
