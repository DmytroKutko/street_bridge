import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/core/widgets/guest_avatar_pill.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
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
              return _ExitHudButton(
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

class _ExitHudButton extends StatefulWidget {
  const _ExitHudButton({required this.compact, required this.onPressed});

  final bool compact;
  final VoidCallback? onPressed;

  @override
  State<_ExitHudButton> createState() => _ExitHudButtonState();
}

class _ExitHudButtonState extends State<_ExitHudButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final dimension = widget.compact ? 44.0 : 52.0;
    final iconSize = widget.compact ? 22.0 : 24.0;
    final borderColor = !_enabled
        ? AppColors.textMuted
        : (_hovered || _pressed)
        ? AppColors.accentNeonCyan
        : AppColors.borderHud;
    final fillColor = !_enabled
        ? AppColors.bgPanelDark
        : _pressed
        ? AppColors.surfaceAvatarBg
        : _hovered
        ? AppColors.surfaceButtonHover
        : AppColors.surfaceHud;
    final iconColor = !_enabled
        ? AppColors.textMuted
        : (_hovered || _pressed)
        ? AppColors.textLight
        : AppColors.accentTextCyan;

    return Semantics(
      identifier: 'menu_exit_button',
      button: true,
      enabled: _enabled,
      label: 'main_menu.exit'.tr(),
      onTap: _enabled ? widget.onPressed : null,
      // Single node: the Tooltip would otherwise repeat the label.
      excludeSemantics: true,
      child: Tooltip(
        message: 'main_menu.exit'.tr(),
        child: MouseRegion(
          key: const ValueKey<String>('menu_exit_button'),
          cursor: _enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: GestureDetector(
            onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: _enabled
                ? () => setState(() => _pressed = false)
                : null,
            onTap: _enabled ? widget.onPressed : null,
            child: AnimatedScale(
              scale: _pressed ? 0.95 : 1.0,
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: dimension,
                height: dimension,
                decoration: ShapeDecoration(
                  color: fillColor,
                  shape: PixelNotchedBorder(
                    borderColor: borderColor,
                    strokeWidth: AppSpacing.pixelStrokeSm,
                    notchSize: AppSpacing.pixelNotchSm,
                    glowColor: _enabled && _hovered
                        ? AppColors.accentNeonCyan.withValues(alpha: 0.45)
                        : null,
                    glowBlurSigma: _enabled && _hovered ? 8 : 0,
                  ),
                ),
                child: Center(
                  child: Assets.icons.iconExit.svg(
                    width: iconSize,
                    height: iconSize,
                    colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
