import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_state.dart';
import 'package:street_bridge/features/settings/presentation/widgets/pixel_sfx_switch_widget.dart';

/// Midnight Club Options modal hosting the MVP Sound Effects (SFX) toggle.
class OptionsModal extends StatelessWidget {
  const OptionsModal({required this.onClose, super.key});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return PixelModalBackdrop(
      maxWidth: 440,
      onDismiss: onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'options.title'.tr().toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTypography.gameDisplay(),
          ),
          const SizedBox(height: AppSpacing.lg),
          BlocSelector<SettingsBloc, SettingsState, bool>(
            selector: (state) => state.sfxEnabled,
            builder: (context, sfxEnabled) {
              return _SoundEffectsRow(
                sfxEnabled: sfxEnabled,
                onToggle: () => context.read<SettingsBloc>().add(
                  ToggleSfxRequested(enabled: !sfxEnabled),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: 220,
            child: PixelButton(
              semanticsId: 'options_close_button',
              label: 'common.actions.close'.tr(),
              height: 48,
              fontSize: 18,
              expand: true,
              onPressed: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundEffectsRow extends StatelessWidget {
  const _SoundEffectsRow({required this.sfxEnabled, required this.onToggle});

  final bool sfxEnabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.fromBorderSide(
          BorderSide(color: AppColors.borderHud, width: 1.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'options.sound_effects'.tr(),
                style: AppTypography.gameHud(
                  fontSize: 18,
                  color: AppColors.textLight,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            PixelSfxSwitchWidget(enabled: sfxEnabled, onToggle: onToggle),
          ],
        ),
      ),
    );
  }
}
