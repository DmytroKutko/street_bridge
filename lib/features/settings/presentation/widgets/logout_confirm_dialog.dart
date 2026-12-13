import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_event.dart';

/// "Log out?" confirmation layered above the Options modal.
class LogoutConfirmDialog extends StatelessWidget {
  const LogoutConfirmDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AccountSettingsBloc>();
    void cancel() => bloc.add(const LogoutConfirmationToggled(isOpen: false));
    return PixelModalBackdrop(
      maxWidth: 400,
      borderColor: AppColors.statusError,
      onDismiss: cancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'options.logout_title'.tr(),
            textAlign: TextAlign.center,
            style: AppTypography.modalTitle(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'options.logout_body'.tr(),
            textAlign: TextAlign.center,
            style: AppTypography.body(),
          ),
          const SizedBox(height: AppSpacing.lg),
          PixelButton(
            semanticsId: 'logout_confirm_button',
            label: 'options.logout'.tr(),
            variant: PixelButtonVariant.danger,
            expand: true,
            height: 48,
            fontSize: 18,
            onPressed: () => bloc.add(const LogoutConfirmed()),
          ),
          const SizedBox(height: AppSpacing.sm),
          PixelButton(
            semanticsId: 'logout_cancel_button',
            label: 'common.actions.cancel'.tr(),
            expand: true,
            height: 48,
            fontSize: 18,
            onPressed: cancel,
          ),
        ],
      ),
    );
  }
}
