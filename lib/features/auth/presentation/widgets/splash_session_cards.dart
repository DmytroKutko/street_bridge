import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';

/// Locked registered session: retry the biometric / device PIN prompt, or
/// sign out and continue as a new guest (then sign in again).
class SplashLockCard extends StatelessWidget {
  const SplashLockCard({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    return _SplashChoiceCard(
      title: 'splash.locked_title'.tr(),
      body: 'splash.locked_body'.tr(),
      primaryId: 'splash_unlock_button',
      primaryLabel: 'splash.unlock'.tr(),
      onPrimary: () => bloc.add(
        BiometricUnlockRequested(reason: 'splash.unlock_reason'.tr()),
      ),
      secondaryId: 'splash_sign_in_again_button',
      secondaryLabel: 'splash.sign_in_again'.tr(),
      onSecondary: () => bloc.add(const LockedSignOutRequested()),
    );
  }
}

/// One-time "Sign in with Face ID / fingerprint?" offer after sign-in.
class SplashBiometricOfferCard extends StatelessWidget {
  const SplashBiometricOfferCard({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    return _SplashChoiceCard(
      title: 'splash.biometric_offer_title'.tr(),
      body: 'splash.biometric_offer_body'.tr(),
      primaryId: 'biometric_offer_enable_button',
      primaryLabel: 'splash.enable'.tr(),
      onPrimary: () => bloc.add(
        BiometricOfferDecided(
          enable: true,
          reason: 'splash.biometric_enable_reason'.tr(),
        ),
      ),
      secondaryId: 'biometric_offer_decline_button',
      secondaryLabel: 'splash.not_now'.tr(),
      onSecondary: () => bloc.add(const BiometricOfferDecided(enable: false)),
    );
  }
}

class _SplashChoiceCard extends StatelessWidget {
  const _SplashChoiceCard({
    required this.title,
    required this.body,
    required this.primaryId,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryId,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final String title;
  final String body;
  final String primaryId;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryId;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      borderColor: AppColors.accentNeonCyan,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.modalTitle(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(body, textAlign: TextAlign.center, style: AppTypography.body()),
          const SizedBox(height: AppSpacing.lg),
          PixelButton(
            semanticsId: primaryId,
            label: primaryLabel,
            variant: PixelButtonVariant.primary,
            expand: true,
            onPressed: onPrimary,
          ),
          const SizedBox(height: AppSpacing.sm),
          PixelButton(
            semanticsId: secondaryId,
            label: secondaryLabel,
            expand: true,
            height: 46,
            fontSize: 17,
            onPressed: onSecondary,
          ),
        ],
      ),
    );
  }
}
