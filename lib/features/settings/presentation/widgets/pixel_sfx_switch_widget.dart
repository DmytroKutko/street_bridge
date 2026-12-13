import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_typography.dart';

/// Midnight Club glowing neon ON/OFF switch (Sound Effects by default; also
/// reused for the biometric unlock toggle).
class PixelSfxSwitchWidget extends StatelessWidget {
  const PixelSfxSwitchWidget({
    required this.enabled,
    required this.onToggle,
    this.semanticsId = 'options_sfx_toggle',
    this.semanticsLabelKey = 'options.sound_effects',
    super.key,
  });

  final bool enabled;
  final VoidCallback onToggle;
  final String semanticsId;

  /// Translation key of the setting name announced with the ON/OFF value.
  final String semanticsLabelKey;

  @override
  Widget build(BuildContext context) {
    final borderColor = enabled
        ? AppColors.accentNeonCyan
        : AppColors.borderHud;
    final labelText = enabled ? 'options.on'.tr() : 'options.off'.tr();

    return Semantics(
      identifier: semanticsId,
      toggled: enabled,
      button: true,
      label: '${semanticsLabelKey.tr()} $labelText',
      onTap: onToggle,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: ValueKey<String>(semanticsId),
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: 88,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: enabled
                  ? AppColors.surfaceButtonHover
                  : AppColors.bgPanelDark,
              border: Border.all(color: borderColor, width: 2),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: AppColors.accentNeonCyan.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!enabled) const _ToggleThumb(enabled: false),
                Expanded(
                  child: Text(
                    labelText,
                    textAlign: TextAlign.center,
                    style: AppTypography.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: enabled
                          ? AppColors.textLight
                          : AppColors.textMuted,
                    ),
                  ),
                ),
                if (enabled) const _ToggleThumb(enabled: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleThumb extends StatelessWidget {
  const _ToggleThumb({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: enabled ? AppColors.accentNeonTube : AppColors.textMuted,
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.accentNeonTube.withValues(alpha: 0.7),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
    );
  }
}
