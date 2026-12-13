import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';

/// Sign in / Register tab switcher.
class AccountModeTabs extends StatelessWidget {
  const AccountModeTabs({required this.mode, super.key});

  final AccountMode mode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _AccountTab(
            target: AccountMode.signIn,
            current: mode,
            semanticsId: 'account_tab_sign_in',
            label: 'account.tab_sign_in'.tr(),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _AccountTab(
            target: AccountMode.register,
            current: mode,
            semanticsId: 'account_tab_register',
            label: 'account.tab_register'.tr(),
          ),
        ),
      ],
    );
  }
}

class _AccountTab extends StatelessWidget {
  const _AccountTab({
    required this.target,
    required this.current,
    required this.semanticsId,
    required this.label,
  });

  final AccountMode target;
  final AccountMode current;
  final String semanticsId;
  final String label;

  @override
  Widget build(BuildContext context) {
    return PixelButton(
      semanticsId: semanticsId,
      label: label,
      variant: current == target
          ? PixelButtonVariant.primary
          : PixelButtonVariant.secondary,
      expand: true,
      height: 44,
      fontSize: 16,
      onPressed: () =>
          context.read<AccountBloc>().add(AccountModeChanged(target)),
    );
  }
}
