import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_text_field.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_rules.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';
import 'package:street_bridge/features/auth/presentation/widgets/nickname_check_text.dart';

/// Email + password form for both tabs (plus nickname when registering),
/// wrapped in an [AutofillGroup] so the OS password manager offers to save
/// and fill credentials.
class AccountEmailForm extends StatefulWidget {
  const AccountEmailForm({required this.mode, super.key});

  final AccountMode mode;

  @override
  State<AccountEmailForm> createState() => _AccountEmailFormState();
}

class _AccountEmailFormState extends State<AccountEmailForm> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const int _minPasswordLength = 6;

  final _nickname = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showValidation = false;

  bool get _isRegister => widget.mode == AccountMode.register;

  @override
  void dispose() {
    _nickname.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? get _emailError =>
      _showValidation && !_emailPattern.hasMatch(_email.text.trim())
      ? 'account.validation.email'.tr()
      : null;

  String? get _passwordError =>
      _showValidation && _password.text.length < _minPasswordLength
      ? 'account.validation.password'.tr()
      : null;

  void _revalidate(String _) {
    if (_showValidation) setState(() {});
  }

  void _submit() {
    final nicknameOk = !_isRegister || NicknameRules.isValid(_nickname.text);
    final valid =
        _emailPattern.hasMatch(_email.text.trim()) &&
        _password.text.length >= _minPasswordLength &&
        nicknameOk;
    if (!valid) {
      setState(() => _showValidation = true);
      return;
    }
    context.read<AccountBloc>().add(
      AccountEmailSubmitted(
        email: _email.text,
        password: _password.text,
        nickname: _isRegister ? _nickname.text : '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select<AccountBloc, bool>(
      (bloc) => bloc.state.status == AccountStatus.submitting,
    );
    final nicknameTaken = context.select<AccountBloc, bool>(
      (bloc) => bloc.state.nicknameCheck == NicknameCheckStatus.taken,
    );
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isRegister) ...[
            _NicknameField(
              controller: _nickname,
              enabled: !isBusy,
              showInvalid:
                  _showValidation && !NicknameRules.isValid(_nickname.text),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          PixelTextField(
            semanticsId: 'account_email_field',
            label: 'account.email'.tr(),
            controller: _email,
            enabled: !isBusy,
            autofillHints: const [AutofillHints.email, AutofillHints.username],
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            errorText: _emailError,
            onChanged: _revalidate,
          ),
          const SizedBox(height: AppSpacing.md),
          PixelTextField(
            semanticsId: 'account_password_field',
            label: 'account.password'.tr(),
            controller: _password,
            enabled: !isBusy,
            obscureText: true,
            autofillHints: [
              if (_isRegister)
                AutofillHints.newPassword
              else
                AutofillHints.password,
            ],
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            errorText: _passwordError,
            onChanged: _revalidate,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          PixelButton(
            semanticsId: 'account_submit_button',
            label: _isRegister
                ? 'account.submit_register'.tr()
                : 'account.submit_sign_in'.tr(),
            variant: PixelButtonVariant.primary,
            expand: true,
            height: 50,
            fontSize: 19,
            isLoading: isBusy,
            onPressed: _isRegister && nicknameTaken ? null : _submit,
          ),
          if (!_isRegister) ...[
            const SizedBox(height: AppSpacing.sm),
            PixelButton(
              semanticsId: 'account_forgot_password_button',
              label: 'account.forgot_password'.tr(),
              compact: true,
              height: 40,
              fontSize: 14,
              onPressed: isBusy
                  ? null
                  : () {
                      if (!_emailPattern.hasMatch(_email.text.trim())) {
                        setState(() => _showValidation = true);
                        return;
                      }
                      context.read<AccountBloc>().add(
                        AccountPasswordResetRequested(_email.text),
                      );
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class _NicknameField extends StatelessWidget {
  const _NicknameField({
    required this.controller,
    required this.enabled,
    required this.showInvalid,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool showInvalid;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AccountBloc, AccountState, NicknameCheckStatus>(
      selector: (state) => state.nicknameCheck,
      builder: (context, check) {
        final helper = nicknameCheckHelper(check);
        return PixelTextField(
          semanticsId: 'account_nickname_field',
          label: 'account.nickname'.tr(),
          controller: controller,
          enabled: enabled,
          autofillHints: const [AutofillHints.newUsername],
          maxLength: NicknameRules.maxLength,
          textInputAction: TextInputAction.next,
          helperText: helper.text,
          helperColor: helper.color,
          errorText: showInvalid ? 'account.validation.nickname'.tr() : null,
          onChanged: (value) =>
              context.read<AccountBloc>().add(AccountNicknameChanged(value)),
        );
      },
    );
  }
}

/// Saves the just-used credentials to the OS password manager.
void commitAutofill() => TextInput.finishAutofillContext();
