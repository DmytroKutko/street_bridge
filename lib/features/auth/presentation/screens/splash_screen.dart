import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/failure_message.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_state.dart';
import 'package:street_bridge/features/auth/presentation/widgets/splash_session_cards.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Cold-start Midnight Club splash restoring the persisted session: biometric
/// unlock, nickname requirement, one-time biometric offer, then Main Menu.
class SplashScreen extends StatefulWidget {
  const SplashScreen({this.initialToast, super.key});

  /// Message from a finished account flow, forwarded to the Main Menu.
  final String? initialToast;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(
      BootstrapSessionRequested(unlockReason: 'splash.unlock_reason'.tr()),
    );
  }

  String? _menuToast(AuthState state) {
    final lines = <String>[
      ?widget.initialToast,
      if (state.biometricDeclined) 'account.toasts.biometric_declined'.tr(),
      if (state.biometricEnableFailed) 'account.toasts.biometric_failed'.tr(),
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  void _onStatusChanged(BuildContext context, AuthState state) {
    switch (state.status) {
      case AuthStatus.authenticated:
        context.go(AppRoutes.menu, extra: _menuToast(state));
      case AuthStatus.needsNickname:
        context.go(AppRoutes.nickname);
      case AuthStatus.initial ||
          AuthStatus.loading ||
          AuthStatus.locked ||
          AuthStatus.offerBiometrics ||
          AuthStatus.failure:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatusChanged,
      child: Scaffold(
        backgroundColor: AppColors.bgIcon,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _SplashLogo(),
                    const SizedBox(height: AppSpacing.xl),
                    BlocBuilder<AuthBloc, AuthState>(
                      buildWhen: (previous, current) =>
                          previous.status != current.status ||
                          previous.failure != current.failure ||
                          previous.profile != current.profile,
                      builder: (context, state) =>
                          _SplashStatusPanel(state: state),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashStatusPanel extends StatelessWidget {
  const _SplashStatusPanel({required this.state});

  final AuthState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    return switch (state.status) {
      AuthStatus.failure => _SplashErrorCard(
        failure: state.failure,
        onRetry: () => bloc.add(
          BootstrapSessionRequested(unlockReason: 'splash.unlock_reason'.tr()),
        ),
      ),
      AuthStatus.locked => const SplashLockCard(),
      AuthStatus.offerBiometrics => const SplashBiometricOfferCard(),
      _ => _SplashLoadingStatus(displayName: state.profile?.displayName),
    };
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    return Assets.images.appIcon1024
        .image(width: 140, height: 140, fit: BoxFit.contain)
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .scale(
          begin: const Offset(0.96, 0.96),
          end: const Offset(1.04, 1.04),
          duration: 1400.ms,
          curve: Curves.easeInOut,
        );
  }
}

class _SplashLoadingStatus extends StatelessWidget {
  const _SplashLoadingStatus({this.displayName});

  /// Cached nickname of the returning guest, shown before the session resolves.
  final String? displayName;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.accentNeonCyan,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (displayName case final name? when name.isNotEmpty) ...[
          Text(
            'splash.welcome_back'.tr(namedArgs: {'name': name}),
            textAlign: TextAlign.center,
            style: AppTypography.gameStatus(
              fontSize: 17,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(
          'splash.connecting_session'.tr(),
          textAlign: TextAlign.center,
          style: AppTypography.gameStatus(
            fontSize: 15,
            color: AppColors.accentTextCyan,
          ),
        ),
      ],
    );
  }
}

class _SplashErrorCard extends StatelessWidget {
  const _SplashErrorCard({required this.failure, required this.onRetry});

  final Failure? failure;
  final VoidCallback onRetry;

  String _resolveMessage() {
    return switch (failure) {
      UnsupportedPlatformFailure() => 'common.errors.unsupported_platform'.tr(),
      NetworkFailure() => 'common.errors.network'.tr(),
      AuthFailure() => 'common.errors.auth'.tr(),
      _ => failureMessage(failure),
    };
  }

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      borderColor: AppColors.statusError,
      glowColor: AppColors.statusError.withValues(alpha: 0.3),
      glowBlurSigma: 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'splash.error_title'.tr(),
            textAlign: TextAlign.center,
            style: AppTypography.modalTitle(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _resolveMessage(),
            textAlign: TextAlign.center,
            style: AppTypography.body(),
          ),
          const SizedBox(height: AppSpacing.lg),
          PixelButton(
            semanticsId: 'splash_retry_button',
            label: 'common.actions.retry'.tr(),
            variant: PixelButtonVariant.primary,
            expand: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
