import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';

/// `Add Bot` action inside the host's Add Player picker
/// (`lobby_add_bot_button`); disabled while no slot is open or submitting.
class AddBotButton extends StatelessWidget {
  const AddBotButton({
    required this.isEnabled,
    required this.onPressed,
    super.key,
  });

  final bool isEnabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return PixelButton(
      label: 'lobby.add_bot'.tr(),
      semanticsId: 'lobby_add_bot_button',
      leading: BotIcon(
        semanticsLabel: 'lobby.bot_label'.tr(),
        size: 18,
        color: isEnabled ? AppColors.accentTextCyan : AppColors.textMuted,
      ),
      height: 42,
      fontSize: 15,
      expand: true,
      onPressed: isEnabled ? onPressed : null,
    );
  }
}
