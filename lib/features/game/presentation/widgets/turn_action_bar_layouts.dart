import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';

/// Phone / Portrait Tablet: optional `Clear` / `Draw` row above full-width
/// `Pass` + `Play`.
class TurnActionStack extends StatelessWidget {
  const TurnActionStack({
    required this.isPhone,
    required this.clearBtn,
    required this.drawBtn,
    required this.passBtn,
    required this.playBtn,
    super.key,
  });

  final bool isPhone;
  final Widget? clearBtn;
  final Widget? drawBtn;
  final Widget passBtn;
  final Widget playBtn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isPhone ? double.infinity : 540),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (clearBtn != null || drawBtn != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      clearBtn ?? const SizedBox.shrink(),
                      drawBtn ?? const SizedBox.shrink(),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(child: passBtn),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: playBtn),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Landscape Tablet / Desktop: fixed 2×2 grid docked bottom-right. Absent
/// `Clear` / `Draw` keep their slot so the other buttons never jump.
class TurnActionCluster extends StatelessWidget {
  const TurnActionCluster({
    required this.buttonSize,
    required this.clearBtn,
    required this.drawBtn,
    required this.passBtn,
    required this.playBtn,
    super.key,
  });

  final Size buttonSize;
  final Widget? clearBtn;
  final Widget? drawBtn;
  final Widget passBtn;
  final Widget playBtn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      child: Align(
        alignment: Alignment.bottomRight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ClusterSlot(size: buttonSize, child: clearBtn),
                const SizedBox(width: AppSpacing.xs),
                _ClusterSlot(size: buttonSize, child: drawBtn),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ClusterSlot(size: buttonSize, child: passBtn),
                const SizedBox(width: AppSpacing.xs),
                _ClusterSlot(size: buttonSize, child: playBtn),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Fixed-size grid cell; stays reserved when [child] is absent.
class _ClusterSlot extends StatelessWidget {
  const _ClusterSlot({required this.size, required this.child});

  final Size size;
  final Widget? child;

  @override
  Widget build(BuildContext context) =>
      SizedBox.fromSize(size: size, child: child);
}

/// Full-cell [PixelButton] sized for the Landscape/Desktop cluster.
class TurnActionClusterButton extends StatelessWidget {
  const TurnActionClusterButton({
    required this.size,
    required this.semanticsId,
    required this.label,
    required this.onPressed,
    this.variant = PixelButtonVariant.secondary,
    this.suggested = false,
    this.isLoading = false,
    super.key,
  });

  final Size size;
  final String semanticsId;
  final String label;
  final VoidCallback? onPressed;
  final PixelButtonVariant variant;
  final bool suggested;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => PixelButton(
    semanticsId: semanticsId,
    label: label,
    variant: variant,
    height: size.height,
    fontSize: size.height >= 64 ? 22 : 20,
    expand: true,
    suggested: suggested,
    isLoading: isLoading,
    onPressed: onPressed,
  );
}
