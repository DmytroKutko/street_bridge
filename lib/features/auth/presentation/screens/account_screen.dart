import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';
import 'package:street_bridge/features/auth/presentation/widgets/account_email_form.dart';
import 'package:street_bridge/features/auth/presentation/widgets/account_mode_tabs.dart';
import 'package:street_bridge/features/auth/presentation/widgets/account_social_buttons.dart';
import 'package:street_bridge/features/auth/presentation/widgets/auth_failure_message.dart';
import 'package:street_bridge/features/auth/presentation/widgets/guest_import_dialog.dart';

/// Sign in / Register screen opened from the guest pill or Options.
///
/// Every finished flow returns to the splash, which re-bootstraps the new
/// identity (profile, Realtime, biometric offer) in one place.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  static String? _completionToast(AccountState state) {
    final lines = <String>[
      if (state.importedMatches > 0)
        'account.toasts.imported'.plural(state.importedMatches, name: 'count'),
      if (state.failure != null) 'account.errors.import_failed'.tr(),
      if (state.verificationEmailSent) 'account.toasts.verification_sent'.tr(),
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  void _onStateChanged(BuildContext context, AccountState state) {
    switch (state.status) {
      case AccountStatus.completed:
        commitAutofill();
        context.go(AppRoutes.splash, extra: _completionToast(state));
      case AccountStatus.needsNickname:
        commitAutofill();
        context.go(AppRoutes.nickname);
      case AccountStatus.preparing ||
          AccountStatus.idle ||
          AccountStatus.submitting ||
          AccountStatus.awaitingImportDecision:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AccountBloc, AccountState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: _onStateChanged,
        ),
        BlocListener<AccountBloc, AccountState>(
          listenWhen: (previous, current) =>
              !previous.passwordResetSent && current.passwordResetSent,
          listener: (context, _) => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('account.password_reset_sent'.tr())),
          ),
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.bgIcon,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const SafeArea(child: _AccountBody()),
            BlocSelector<AccountBloc, AccountState, int?>(
              selector: (state) =>
                  state.status == AccountStatus.awaitingImportDecision
                  ? state.guestMatchCount
                  : null,
              builder: (context, matchCount) {
                if (matchCount == null) return const SizedBox.shrink();
                return GuestImportDialog(
                  matchCount: matchCount,
                  onDecided: (accept) => context.read<AccountBloc>().add(
                    AccountImportDecided(accept: accept),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountBody extends StatelessWidget {
  const _AccountBody();

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AccountBloc, AccountMode>(
      (bloc) => bloc.state.mode,
    );
    final isPreparing = context.select<AccountBloc, bool>(
      (bloc) => bloc.state.status == AccountStatus.preparing,
    );
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const _AccountHeader(),
              const SizedBox(height: AppSpacing.lg),
              AccountModeTabs(mode: mode),
              const SizedBox(height: AppSpacing.lg),
              if (isPreparing)
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.accentNeonCyan,
                  ),
                )
              else ...[
                // Keyed by mode so each tab gets a fresh AutofillGroup.
                AccountEmailForm(key: ValueKey(mode), mode: mode),
                const _AccountFailureText(),
                const AccountSocialButtons(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PixelButton(
          semanticsId: 'account_back_button',
          label: 'common.actions.back'.tr(),
          compact: true,
          height: 40,
          fontSize: 14,
          onPressed: () => context.go(AppRoutes.menu),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'account.title'.tr().toUpperCase(),
              style: AppTypography.gameDisplay(),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountFailureText extends StatelessWidget {
  const _AccountFailureText();

  @override
  Widget build(BuildContext context) {
    final failure = context.select<AccountBloc, Failure?>(
      (bloc) =>
          bloc.state.status == AccountStatus.idle ? bloc.state.failure : null,
    );
    if (failure == null || isCancelledFailure(failure)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Text(
        authFailureMessage(failure),
        textAlign: TextAlign.center,
        style: AppTypography.body(color: AppColors.statusError),
      ),
    );
  }
}
