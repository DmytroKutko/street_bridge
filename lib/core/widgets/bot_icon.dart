import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Tabler `robot` icon marking a server-driven bot seat (lobby rows, HUD
/// pills, match history), tinted [AppColors.accentTextCyan] by default.
class BotIcon extends StatelessWidget {
  const BotIcon({
    required this.semanticsLabel,
    this.size = 16,
    this.color = AppColors.accentTextCyan,
    super.key,
  });

  /// Spoken label (e.g. the localized `Bot`), since the icon replaces text.
  final String semanticsLabel;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      child: Assets.icons.iconBot.svg(
        key: const ValueKey<String>('bot_icon'),
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }
}
