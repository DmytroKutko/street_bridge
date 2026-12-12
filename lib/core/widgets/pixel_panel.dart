import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';

/// Stepped pixel-notched surface container matching Midnight Club panels & HUDs.
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.backgroundColor = AppColors.bgPanelDark,
    this.borderColor = AppColors.borderHud,
    this.strokeWidth = AppSpacing.pixelStroke,
    this.notchSize = AppSpacing.pixelNotch,
    this.glowColor,
    this.glowBlurSigma = 0,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color borderColor;
  final double strokeWidth;
  final double notchSize;
  final Color? glowColor;
  final double glowBlurSigma;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: backgroundColor,
        shape: PixelNotchedBorder(
          borderColor: borderColor,
          strokeWidth: strokeWidth,
          notchSize: notchSize,
          glowColor: glowColor,
          glowBlurSigma: glowBlurSigma,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Scrimmed Midnight Club modal container with smooth fade + scale entry.
class PixelModalBackdrop extends StatelessWidget {
  const PixelModalBackdrop({
    required this.child,
    this.maxWidth = 460,
    this.borderColor = AppColors.accentNeonCyan,
    this.onDismiss,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final Color borderColor;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.overlayScrim,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (onDismiss != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: const SizedBox.expand(),
            ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child:
                      PixelPanel(
                            borderColor: borderColor,
                            glowColor: borderColor.withValues(alpha: 0.35),
                            glowBlurSigma: 14,
                            child: child,
                          )
                          .animate()
                          .fadeIn(duration: 160.ms, curve: Curves.easeOut)
                          .scale(
                            begin: const Offset(0.95, 0.95),
                            end: const Offset(1, 1),
                            duration: 180.ms,
                            curve: Curves.easeOutCubic,
                          ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 140.ms, curve: Curves.easeOut);
  }
}
