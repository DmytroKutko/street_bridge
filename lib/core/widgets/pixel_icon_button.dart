import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Square pixel-notched HUD button showing a single tinted SVG icon.
///
/// Disabled when [onPressed] is `null`.
class PixelIconButton extends StatefulWidget {
  const PixelIconButton({
    required this.semanticsId,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.compact = false,
    super.key,
  });

  /// Stable `Semantics` identifier, also used as the [ValueKey].
  final String semanticsId;

  /// Localized tooltip and accessibility label.
  final String label;
  final SvgGenImage icon;

  /// Phone size (`44 px` instead of `52 px`).
  final bool compact;
  final VoidCallback? onPressed;

  @override
  State<PixelIconButton> createState() => _PixelIconButtonState();
}

class _PixelIconButtonState extends State<PixelIconButton> {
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
      identifier: widget.semanticsId,
      button: true,
      enabled: _enabled,
      label: widget.label,
      onTap: _enabled ? widget.onPressed : null,
      // Single node: the Tooltip would otherwise repeat the label.
      excludeSemantics: true,
      child: Tooltip(
        message: widget.label,
        child: MouseRegion(
          key: ValueKey<String>(widget.semanticsId),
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
                  child: widget.icon.svg(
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
