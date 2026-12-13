import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_state.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_state.dart';
import 'package:street_bridge/features/settings/presentation/widgets/logout_confirm_dialog.dart';
import 'package:street_bridge/features/settings/presentation/widgets/options_account_section.dart';
import 'package:street_bridge/features/settings/presentation/widgets/pixel_sfx_switch_widget.dart';

/// Midnight Club Options modal: Sound Effects toggle and the Account section.
class OptionsModal extends StatelessWidget {
  const OptionsModal({required this.onClose, super.key});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AccountSettingsBloc, AccountSettingsState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == AccountSettingsStatus.signedOut,
      listener: (context, _) =>
          context.go(AppRoutes.splash, extra: 'account.toasts.signed_out'.tr()),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _OptionsPanel(onClose: onClose),
          BlocSelector<AccountSettingsBloc, AccountSettingsState, bool>(
            selector: (state) => state.isLogoutConfirmOpen,
            builder: (context, isOpen) =>
                isOpen ? const LogoutConfirmDialog() : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _OptionsPanel extends StatelessWidget {
  const _OptionsPanel({required this.onClose});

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
          const SizedBox(height: AppSpacing.md),
          const OptionsAccountSection(),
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
