import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Renders a single Street Bridge suit SVG tinted to `#0F172A` or `#DC2626`.
class SuitSvgIcon extends StatelessWidget {
  const SuitSvgIcon({
    required this.suitWire,
    this.size = 20,
    this.colorOverride,
    super.key,
  });

  final String suitWire;
  final double size;
  final Color? colorOverride;

  bool get _isRed => suitWire == 'hearts' || suitWire == 'diamonds';

  @override
  Widget build(BuildContext context) {
    final color =
        colorOverride ??
        (_isRed ? AppColors.cardSuitRed : AppColors.cardSuitBlack);
    final filter = ColorFilter.mode(color, BlendMode.srcIn);

    return switch (suitWire) {
      'hearts' => Assets.cards.suitHeart.svg(
        width: size,
        height: size,
        colorFilter: filter,
      ),
      'diamonds' => Assets.cards.suitDiamond.svg(
        width: size,
        height: size,
        colorFilter: filter,
      ),
      'clubs' => Assets.cards.suitClub.svg(
        width: size,
        height: size,
        colorFilter: filter,
      ),
      _ => Assets.cards.suitSpade.svg(
        width: size,
        height: size,
        colorFilter: filter,
      ),
    };
  }
}

/// Procedural Street Bridge playing card widget (`120 × 164` aspect ratio,
/// `#F8F6F0` face, `Roboto` Bold corner ranks, and shared suit SVGs).
class ProceduralCardWidget extends StatelessWidget {
  const ProceduralCardWidget({
    required this.rankLabel,
    required this.suitWire,
    this.width = 76,
    this.isPlayable = false,
    this.isSelected = false,
    this.isDimmed = false,
    this.orderBadge,
    super.key,
  });

  final String rankLabel;
  final String suitWire;
  final double width;
  final bool isPlayable;
  final bool isSelected;
  final bool isDimmed;
  final int? orderBadge;

  static const double aspectRatio = 120 / 164;

  @override
  Widget build(BuildContext context) {
    final height = width / aspectRatio;
    final scale = width / 120.0;
    final isRed = suitWire == 'hearts' || suitWire == 'diamonds';
    final inkColor = isRed ? AppColors.cardSuitRed : AppColors.cardSuitBlack;
    final borderColor = isSelected
        ? AppColors.accentNeonTube
        : isPlayable
        ? AppColors.accentNeonCyan
        : AppColors.cardBorderDefault;
    final rankSize = (rankLabel == '10' ? 19.0 : 21.0) * scale;
    final cornerSuitSize = 15.0 * scale;
    final centerSuitSize = 46.0 * scale;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.cardFace,
              borderRadius: BorderRadius.circular(8 * scale),
              border: Border.all(
                color: borderColor,
                width: isSelected || isPlayable ? 2.5 : 2,
              ),
              boxShadow: [
                if (isSelected || isPlayable)
                  BoxShadow(
                    color: borderColor.withValues(
                      alpha: isSelected ? 0.65 : 0.4,
                    ),
                    blurRadius: isSelected ? 12 : 8,
                    spreadRadius: 1,
                  )
                else
                  const BoxShadow(
                    color: Color(0x66060B16),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7 * scale),
              child: Stack(
                children: [
                  Positioned(
                    top: 6 * scale,
                    left: 7 * scale,
                    child: _CardCornerIndex(
                      rankLabel: rankLabel,
                      suitWire: suitWire,
                      rankSize: rankSize,
                      suitSize: cornerSuitSize,
                      color: inkColor,
                    ),
                  ),
                  Center(
                    child: SuitSvgIcon(
                      suitWire: suitWire,
                      size: centerSuitSize,
                    ),
                  ),
                  Positioned(
                    bottom: 6 * scale,
                    right: 7 * scale,
                    child: Transform.rotate(
                      angle: 3.1415926535,
                      child: _CardCornerIndex(
                        rankLabel: rankLabel,
                        suitWire: suitWire,
                        rankSize: rankSize,
                        suitSize: cornerSuitSize,
                        color: inkColor,
                      ),
                    ),
                  ),
                  if (isDimmed)
                    const Positioned.fill(
                      child: ColoredBox(color: AppColors.cardUnplayableScrim),
                    ),
                ],
              ),
            ),
          ),
          if (orderBadge != null)
            Positioned(
              top: -12 * scale,
              left: 0,
              right: 0,
              child: Center(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.accentNeonCyan,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x9938BDF8), blurRadius: 8),
                    ],
                  ),
                  child: SizedBox(
                    width: 24 * scale.clamp(0.85, 1.3),
                    height: 24 * scale.clamp(0.85, 1.3),
                    child: Center(
                      child: Text(
                        '$orderBadge',
                        style: AppTypography.mono(
                          fontSize: 13 * scale.clamp(0.85, 1.3),
                          fontWeight: FontWeight.w700,
                          color: AppColors.bgRoomDeep,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CardCornerIndex extends StatelessWidget {
  const _CardCornerIndex({
    required this.rankLabel,
    required this.suitWire,
    required this.rankSize,
    required this.suitSize,
    required this.color,
  });

  final String rankLabel;
  final String suitWire;
  final double rankSize;
  final double suitSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          rankLabel,
          style: AppTypography.cardRank(fontSize: rankSize, color: color),
        ),
        const SizedBox(height: 1),
        SuitSvgIcon(suitWire: suitWire, size: suitSize, colorOverride: color),
      ],
    );
  }
}
