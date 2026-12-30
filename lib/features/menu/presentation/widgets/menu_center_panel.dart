import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_reconnect_strip.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Center Main Menu column containing the neon Street Bridge logo, optional
/// paused-match reconnect strip, and the 3-button Midnight Club panel.
class MenuCenterPanel extends StatelessWidget {
  const MenuCenterPanel({required this.formFactor, super.key});

  final ScreenFormFactor formFactor;

  double get _logoWidth => switch (formFactor) {
    ScreenFormFactor.phone => 270,
    ScreenFormFactor.tabletPortrait => 390,
    ScreenFormFactor.tabletLandscape => 360,
    ScreenFormFactor.desktop => 410,
  };

  double get _panelMaxWidth => switch (formFactor) {
    ScreenFormFactor.phone => 320,
    ScreenFormFactor.tabletPortrait => 420,
    ScreenFormFactor.tabletLandscape => 380,
    ScreenFormFactor.desktop => 400,
  };

  double get _buttonFontSize => switch (formFactor) {
    ScreenFormFactor.phone => 18,
    ScreenFormFactor.tabletPortrait => 25,
    ScreenFormFactor.tabletLandscape => 22,
    ScreenFormFactor.desktop => 24,
  };

  double get _buttonHeight => switch (formFactor) {
    ScreenFormFactor.phone => 54,
    ScreenFormFactor.tabletPortrait => 64,
    ScreenFormFactor.tabletLandscape => 58,
    ScreenFormFactor.desktop => 62,
  };

  @override
  Widget build(BuildContext context) {
    final isPhone = formFactor.isPhone;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? AppSpacing.md : AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Assets.images.streetBridgeLogo.image(
              width: _logoWidth,
              fit: BoxFit.contain,
            ),
            SizedBox(height: isPhone ? AppSpacing.lg : AppSpacing.xl),
            BlocSelector<
              MenuBloc,
              MenuState,
              ({ActiveMatchSummary? activeMatch, bool isBusy})
            >(
              selector: (state) => (
                activeMatch: state.activeMatch,
                isBusy: state.status == MenuStatus.busy,
              ),
              builder: (context, slice) {
                final match = slice.activeMatch;
                if (match == null || !match.canReconnect) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: MenuReconnectStrip(
                    activeMatch: match,
                    isBusy: slice.isBusy,
                    isPhone: isPhone,
                    onReconnect: () => context.read<MenuBloc>().add(
                      const ReconnectMatchRequested(),
                    ),
                    onLeaveMatch: () => context.read<MenuBloc>().add(
                      const LeavePausedMatchRequested(),
                    ),
                  ),
                );
              },
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _panelMaxWidth),
              child: _PrimaryMenuButtonsPanel(
                isPhone: isPhone,
                buttonHeight: _buttonHeight,
                buttonFontSize: _buttonFontSize,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryMenuButtonsPanel extends StatelessWidget {
  const _PrimaryMenuButtonsPanel({
    required this.isPhone,
    required this.buttonHeight,
    required this.buttonFontSize,
  });

  final bool isPhone;
  final double buttonHeight;
  final double buttonFontSize;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      MenuBloc,
      MenuState,
      ({
        bool canCreateTable,
        bool isBusy,
        bool hasReconnectableMatch,
        bool hasOpenTable,
        bool canReturnToTable,
      })
    >(
      selector: (state) => (
        canCreateTable: state.canCreateTable,
        isBusy: state.status == MenuStatus.busy,
        hasReconnectableMatch: state.hasReconnectableMatch,
        hasOpenTable: state.hasOpenTable,
        canReturnToTable: state.canReturnToTable,
      ),
      builder: (context, slice) {
        return PixelPanel(
          padding: EdgeInsets.all(isPhone ? AppSpacing.md : AppSpacing.lg),
          glowColor: AppColors.accentNeonCyan.withValues(alpha: 0.22),
          glowBlurSigma: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (slice.hasOpenTable)
                PixelButton(
                  semanticsId: 'menu_return_to_table_button',
                  label: 'main_menu.return_to_table'.tr(),
                  variant: PixelButtonVariant.primary,
                  expand: true,
                  height: buttonHeight,
                  fontSize: buttonFontSize,
                  onPressed: slice.canReturnToTable
                      ? () => context.read<MenuBloc>().add(
                          const ReturnToTableRequested(),
                        )
                      : null,
                )
              else
                PixelButton(
                  semanticsId: 'menu_create_table_button',
                  label: 'main_menu.create_table'.tr(),
                  variant: PixelButtonVariant.primary,
                  expand: true,
                  height: buttonHeight,
                  fontSize: buttonFontSize,
                  isLoading: slice.isBusy && !slice.hasReconnectableMatch,
                  onPressed: slice.canCreateTable
                      ? () => context.read<MenuBloc>().add(
                          const CreateTableRequested(),
                        )
                      : null,
                ),
              const SizedBox(height: AppSpacing.md),
              PixelButton(
                semanticsId: 'menu_rules_button',
                label: 'main_menu.rules'.tr(),
                expand: true,
                height: buttonHeight,
                fontSize: buttonFontSize,
                onPressed: slice.isBusy
                    ? null
                    : () => context.go(AppRoutes.rules),
              ),
              const SizedBox(height: AppSpacing.md),
              PixelButton(
                semanticsId: 'menu_options_button',
                label: 'main_menu.options'.tr(),
                expand: true,
                height: buttonHeight,
                fontSize: buttonFontSize,
                onPressed: slice.isBusy
                    ? null
                    : () => context.read<MenuBloc>().add(
                        const OptionsModalToggled(isOpen: true),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
