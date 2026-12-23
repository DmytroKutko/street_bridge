import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/guest_avatar_pill.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_icon_button.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Top HUD bar hosting the `Guest_XXXX` identity pill, compact Match History
/// trigger, and pixel-notched Exit button.
class MenuTopHudBar extends StatelessWidget {
  const MenuTopHudBar({required this.formFactor, super.key});

  final ScreenFormFactor formFactor;

  @override
  Widget build(BuildContext context) {
    final isPhone = formFactor.isPhone;
    final horizontalPad = isPhone ? AppSpacing.md : AppSpacing.lg;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        isPhone ? AppSpacing.sm : AppSpacing.md,
        horizontalPad,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Flexible(
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                BlocSelector<
                  MenuBloc,
                  MenuState,
                  ({String name, bool registered})
                >(
                  selector: (state) =>
                      (name: state.displayName, registered: state.isRegistered),
                  builder: (context, identity) {
                    return GuestAvatarPill(
                      displayName: identity.name,
                      compact: isPhone,
                      onTap: identity.registered
                          ? () => context.read<MenuBloc>().add(
                              const OptionsModalToggled(isOpen: true),
                            )
                          : () => context.go(AppRoutes.account),
                    );
                  },
                ),
                PixelButton(
                  semanticsId: 'menu_history_button',
                  label: 'main_menu.history'.tr(),
                  compact: true,
                  height: isPhone ? 40 : 48,
                  fontSize: isPhone ? 13 : 15,
                  onPressed: () => context.go(AppRoutes.history),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          BlocSelector<MenuBloc, MenuState, bool>(
            selector: (state) =>
                state.status == MenuStatus.busy ||
                state.status == MenuStatus.exited,
            builder: (context, isDisabled) {
              return PixelIconButton(
                semanticsId: 'menu_exit_button',
                label: 'main_menu.exit'.tr(),
                icon: Assets.icons.iconExit,
                compact: isPhone,
                onPressed: isDisabled
                    ? null
                    : () => context.read<MenuBloc>().add(
                        const ExitAppRequested(),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}
