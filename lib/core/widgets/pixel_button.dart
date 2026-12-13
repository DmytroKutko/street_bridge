import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/core/widgets/breathing_shape_fill.dart';

/// Visual emphasis variants for Midnight Club pixel-notched buttons.
enum PixelButtonVariant { primary, secondary, danger, warning, success }

/// Interactive Midnight Club button with stepped pixel-notched frame,
/// hover/press smoothness, and deterministic `ValueKey` + `Semantics`.
///
/// Set [suggested] to flag the button as the recommended next action: its
/// inner fill slowly breathes towards [AppColors.surfaceButtonHint] via
/// [BreathingShapeFill] (static under reduce motion) and its semantics value
/// reads [suggestedSemanticsValue].
class PixelButton extends StatefulWidget {
  const PixelButton({
    required this.label,
    required this.onPressed,
    this.semanticsId,
    this.semanticsLabel,
    this.variant = PixelButtonVariant.secondary,
    this.leading,
    this.height = 54,
    this.fontSize = 20,
    this.compact = false,
    this.expand = false,
    this.isLoading = false,
    this.suggested = false,
    super.key,
  });

  /// Semantics `value` exposed while the [suggested] hint is visible, so UI
  /// tree inspection and smoke tests can detect the hinted action.
  static const String suggestedSemanticsValue = 'hint';

  final String label;
  final VoidCallback? onPressed;
  final String? semanticsId;

  /// Accessibility label override for icon-only buttons (defaults to [label]).
  final String? semanticsLabel;
  final PixelButtonVariant variant;
  final Widget? leading;
  final double height;
  final double fontSize;
  final bool compact;
  final bool expand;
  final bool isLoading;

  /// Highlights the button as the suggested next action (ignored while
  /// disabled).
  final bool suggested;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  bool get _hintActive => widget.suggested && _enabled;

  Color get _borderColor {
    if (!_enabled) return AppColors.textMuted;
    if (_hovered || _pressed) {
      return switch (widget.variant) {
        PixelButtonVariant.primary => AppColors.accentNeonTube,
        PixelButtonVariant.secondary => AppColors.accentNeonCyan,
        PixelButtonVariant.danger => AppColors.statusError,
        PixelButtonVariant.warning => AppColors.statusWarning,
        PixelButtonVariant.success => AppColors.statusOnline,
      };
    }
    return switch (widget.variant) {
      PixelButtonVariant.primary => AppColors.accentNeonCyan,
      PixelButtonVariant.secondary => AppColors.borderButton,
      PixelButtonVariant.danger => AppColors.statusError,
      PixelButtonVariant.warning => AppColors.statusWarning,
      PixelButtonVariant.success => AppColors.statusOnline,
    };
  }

  Color get _fillColor {
    if (!_enabled) return AppColors.bgPanelDark;
    if (_pressed) return AppColors.surfaceAvatarBg;
    if (_hovered) return AppColors.surfaceButtonHover;
    return switch (widget.variant) {
      PixelButtonVariant.primary => AppColors.surfaceButtonHover,
      PixelButtonVariant.secondary => AppColors.surfaceButton,
      PixelButtonVariant.danger => const Color(0xFF2B1322),
      PixelButtonVariant.warning => const Color(0xFF2B2112),
      PixelButtonVariant.success => const Color(0xFF102B22),
    };
  }

  Color get _labelColor {
    if (!_enabled) return AppColors.textMuted;
    if (_hovered || _pressed) return AppColors.textLight;
    return switch (widget.variant) {
      PixelButtonVariant.primary => AppColors.textLight,
      PixelButtonVariant.secondary => AppColors.textPrimary,
      PixelButtonVariant.danger => AppColors.statusError,
      PixelButtonVariant.warning => AppColors.statusWarning,
      PixelButtonVariant.success => AppColors.statusOnline,
    };
  }

  @override
  Widget build(BuildContext context) {
    final notch = widget.compact
        ? AppSpacing.pixelNotchSm
        : AppSpacing.pixelNotch;
    final stroke = widget.compact
        ? AppSpacing.pixelStrokeSm
        : AppSpacing.pixelStroke;
    final glowColor =
        _enabled && (_hovered || widget.variant == PixelButtonVariant.primary)
        ? _borderColor.withValues(alpha: _hovered ? 0.5 : 0.25)
        : null;
    final shape = PixelNotchedBorder(
      borderColor: _borderColor,
      strokeWidth: stroke,
      notchSize: notch,
      glowColor: glowColor,
      glowBlurSigma: glowColor != null ? 8 : 0,
    );

    Widget content = MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOutCubic,
          child: BreathingShapeFill(
            active: _hintActive,
            shape: shape,
            baseColor: _fillColor,
            hintColor: AppColors.surfaceButtonHint,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              height: widget.height,
              width: widget.expand
                  ? double.infinity
                  : widget.label.isEmpty
                  ? widget.height
                  : null,
              padding: widget.label.isEmpty
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(
                      horizontal: widget.compact
                          ? AppSpacing.sm
                          : AppSpacing.lg,
                    ),
              decoration: ShapeDecoration(
                // BreathingShapeFill paints the fill while the hint is shown.
                color: _hintActive ? null : _fillColor,
                shape: shape,
              ),
              child: Center(
                widthFactor: (widget.expand || widget.label.isEmpty) ? null : 1,
                child: _PixelButtonLabel(
                  label: widget.label,
                  leading: widget.leading,
                  isLoading: widget.isLoading,
                  fontSize: widget.fontSize,
                  color: _labelColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.semanticsId != null) {
      content = Semantics(
        identifier: widget.semanticsId,
        button: true,
        enabled: _enabled,
        label: widget.semanticsLabel ?? widget.label,
        value: _hintActive ? PixelButton.suggestedSemanticsValue : null,
        onTap: _enabled ? widget.onPressed : null,
        // One node per button: the inner Text/GestureDetector would otherwise
        // repeat the label ("Exit Exit") in the UI tree and for screen readers.
        excludeSemantics: true,
        child: KeyedSubtree(
          key: ValueKey<String>(widget.semanticsId!),
          child: content,
        ),
      );
    }

    return content;
  }
}

/// Spinner while loading, otherwise optional [leading] icon + single-line
/// label scaled down to fit.
class _PixelButtonLabel extends StatelessWidget {
  const _PixelButtonLabel({
    required this.label,
    required this.leading,
    required this.isLoading,
    required this.fontSize,
    required this.color,
  });

  final String label;
  final Widget? leading;
  final bool isLoading;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2.2, color: color),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?leading,
        if (leading != null && label.isNotEmpty)
          const SizedBox(width: AppSpacing.xs),
        if (label.isNotEmpty)
          Flexible(
            // Longer translations shrink to fit instead of being truncated.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: AppTypography.gameButton(
                  fontSize: fontSize,
                  color: color,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
