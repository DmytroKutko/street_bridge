import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_state.dart';
import 'package:street_bridge/features/settings/presentation/widgets/pixel_sfx_switch_widget.dart';

/// Options → Account: "Sign in / Register" for guests; nickname, email
/// verification, biometric toggle and logout for registered players.
class OptionsAccountSection extends StatelessWidget {
  const OptionsAccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AccountSettingsBloc>().state;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.fromBorderSide(
          BorderSide(color: AppColors.borderHud, width: 1.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'options.account'.tr(),
              style: AppTypography.gameHud(
                fontSize: 18,
                color: AppColors.textLight,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.isRegistered)
              _RegisteredAccountRows(state: state)
            else
              const _GuestAccountRows(),
          ],
        ),
      ),
    );
  }
}

class _GuestAccountRows extends StatelessWidget {
  const _GuestAccountRows();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('options.guest_body'.tr(), style: AppTypography.body()),
        const SizedBox(height: AppSpacing.sm),
        PixelButton(
          semanticsId: 'options_account_sign_in_button',
          label: 'options.sign_in'.tr(),
          variant: PixelButtonVariant.primary,
          expand: true,
          height: 46,
          fontSize: 17,
          onPressed: () => context.go(AppRoutes.account),
        ),
      ],
    );
  }
}

class _RegisteredAccountRows extends StatelessWidget {
  const _RegisteredAccountRows({required this.state});

  final AccountSettingsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AccountSettingsBloc>();
    final isBusy = state.status == AccountSettingsStatus.signingOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          state.profile?.displayName ?? '',
          style: AppTypography.mono(fontSize: 16),
        ),
        if (state.account?.email case final String email)
          Text(email, style: AppTypography.body(fontSize: 13)),
        if (state.needsEmailVerification)
          _VerificationRow(
            sent: state.verificationSent,
            onResend: () => bloc.add(const VerificationEmailResendRequested()),
          ),
        if (state.biometricAvailable) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  'options.biometric_unlock'.tr(),
                  style: AppTypography.gameHud(color: AppColors.textLight),
                ),
              ),
              PixelSfxSwitchWidget(
                enabled: state.biometricEnabled,
                semanticsId: 'options_biometric_switch',
                semanticsLabelKey: 'options.biometric_unlock',
                onToggle: () => bloc.add(
                  BiometricUnlockToggled(
                    enabled: !state.biometricEnabled,
                    reason: 'options.biometric_enable_reason'.tr(),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        PixelButton(
          semanticsId: 'options_logout_button',
          label: 'options.logout'.tr(),
          variant: PixelButtonVariant.danger,
          expand: true,
          height: 44,
          fontSize: 16,
          isLoading: isBusy,
          onPressed: () =>
              bloc.add(const LogoutConfirmationToggled(isOpen: true)),
        ),
      ],
    );
  }
}

class _VerificationRow extends StatelessWidget {
  const _VerificationRow({required this.sent, required this.onResend});

  final bool sent;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              sent
                  ? 'options.verification_sent'.tr()
                  : 'options.email_unverified'.tr(),
              style: AppTypography.body(
                fontSize: 13,
                color: sent ? AppColors.statusOnline : AppColors.statusWarning,
              ),
            ),
          ),
          if (!sent)
            PixelButton(
              semanticsId: 'options_resend_verification_button',
              label: 'options.resend_verification'.tr(),
              compact: true,
              height: 36,
              fontSize: 13,
              onPressed: onResend,
            ),
        ],
      ),
    );
  }
}
