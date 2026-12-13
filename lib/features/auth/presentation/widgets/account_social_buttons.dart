import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Google (Android, iOS, Web) and Apple (iOS only) sign-in buttons; hidden
/// on desktop targets without Firebase Auth.
class AccountSocialButtons extends StatelessWidget {
  const AccountSocialButtons({super.key});

  static bool get isGoogleSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  /// Sign in with Apple is offered on iOS only (owner decision).
  static bool get isAppleSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    if (!isGoogleSupported && !isAppleSupported) {
      return const SizedBox.shrink();
    }
    final isBusy = context.select<AccountBloc, bool>(
      (bloc) => bloc.state.status == AccountStatus.submitting,
    );
    void request(SocialProvider provider) =>
        context.read<AccountBloc>().add(AccountSocialRequested(provider));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.md),
        Text(
          'account.or'.tr(),
          textAlign: TextAlign.center,
          style: AppTypography.gameStatus(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        if (isGoogleSupported)
          PixelButton(
            semanticsId: 'account_google_button',
            label: 'account.google'.tr(),
            leading: Assets.icons.iconGoogle.svg(
              width: _iconSize,
              height: _iconSize,
            ),
            expand: true,
            height: 48,
            fontSize: 17,
            onPressed: isBusy ? null : () => request(SocialProvider.google),
          ),
        if (isGoogleSupported && isAppleSupported)
          const SizedBox(height: AppSpacing.sm),
        if (isAppleSupported)
          PixelButton(
            semanticsId: 'account_apple_button',
            label: 'account.apple'.tr(),
            leading: Assets.icons.iconApple.svg(
              width: _iconSize,
              height: _iconSize,
            ),
            expand: true,
            height: 48,
            fontSize: 17,
            onPressed: isBusy ? null : () => request(SocialProvider.apple),
          ),
      ],
    );
  }
}
