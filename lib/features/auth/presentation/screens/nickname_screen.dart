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
import 'package:street_bridge/core/widgets/pixel_text_field.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_rules.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_state.dart';
import 'package:street_bridge/features/auth/presentation/widgets/auth_failure_message.dart';
import 'package:street_bridge/features/auth/presentation/widgets/nickname_check_text.dart';

/// Nickname step for a registered account that has none yet (first Google /
/// Apple sign-in or an interrupted registration).
class NicknameScreen extends StatelessWidget {
  const NicknameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<NicknameBloc, NicknameState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case NicknameStatus.completed:
            context.go(AppRoutes.splash);
          case NicknameStatus.signedOut:
            context.go(
              AppRoutes.splash,
              extra: 'account.toasts.signed_out'.tr(),
            );
          case NicknameStatus.idle || NicknameStatus.submitting:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgIcon,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: const _NicknameForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NicknameForm extends StatefulWidget {
  const _NicknameForm();

  @override
  State<_NicknameForm> createState() => _NicknameFormState();
}

class _NicknameFormState extends State<_NicknameForm> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!NicknameRules.isValid(_controller.text)) {
      context.read<NicknameBloc>().add(NicknameInputChanged(_controller.text));
      return;
    }
    context.read<NicknameBloc>().add(NicknameSubmitted(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NicknameBloc>().state;
    final isBusy = state.status == NicknameStatus.submitting;
    final helper = nicknameCheckHelper(state.nicknameCheck);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'nickname.title'.tr().toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTypography.gameDisplay(),
            maxLines: 1,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'nickname.body'.tr(),
          textAlign: TextAlign.center,
          style: AppTypography.body(),
        ),
        const SizedBox(height: AppSpacing.lg),
        AutofillGroup(
          child: PixelTextField(
            semanticsId: 'nickname_field',
            label: 'account.nickname'.tr(),
            controller: _controller,
            enabled: !isBusy,
            autofillHints: const [AutofillHints.newUsername],
            maxLength: NicknameRules.maxLength,
            textInputAction: TextInputAction.done,
            helperText: helper.text,
            helperColor: helper.color,
            onChanged: (value) =>
                context.read<NicknameBloc>().add(NicknameInputChanged(value)),
            onSubmitted: (_) => _submit(),
          ),
        ),
        if (state.failure case final Failure failure) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            authFailureMessage(failure),
            textAlign: TextAlign.center,
            style: AppTypography.body(color: AppColors.statusError),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PixelButton(
          semanticsId: 'nickname_submit_button',
          label: 'nickname.submit'.tr(),
          variant: PixelButtonVariant.primary,
          expand: true,
          height: 50,
          fontSize: 19,
          isLoading: isBusy,
          onPressed: state.nicknameCheck == NicknameCheckStatus.taken
              ? null
              : _submit,
        ),
        const SizedBox(height: AppSpacing.sm),
        PixelButton(
          semanticsId: 'nickname_sign_out_button',
          label: 'nickname.sign_out'.tr(),
          compact: true,
          height: 40,
          fontSize: 14,
          onPressed: isBusy
              ? null
              : () => context.read<NicknameBloc>().add(
                  const NicknameSignOutRequested(),
                ),
        ),
      ],
    );
  }
}
