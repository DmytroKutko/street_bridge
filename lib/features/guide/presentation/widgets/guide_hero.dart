import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_card_row.dart';
import 'package:street_bridge/features/guide/presentation/widgets/reveal_once.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Opening of the guide: the club room, a hand of all nine ranks that fans
/// out, and the promise of the game in one sentence.
class GuideHero extends StatelessWidget {
  const GuideHero({super.key});

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width < 600;
    return Stack(
      children: [
        const Positioned.fill(child: _HeroBackdrop()),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            isPhone ? AppSpacing.xl : AppSpacing.xxl,
            AppSpacing.lg,
            isPhone ? 56 : 80,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  const _HandFan(),
                  SizedBox(height: isPhone ? AppSpacing.lg : AppSpacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      'guide.hero.title'.tr(),
                      textAlign: TextAlign.center,
                      style: AppTypography.gameDisplay().copyWith(
                        fontSize: isPhone ? 28 : 40,
                        height: 1.2,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'guide.hero.lead'.tr(),
                    textAlign: TextAlign.center,
                    style: AppTypography.body(
                      fontSize: isPhone ? 17 : 19,
                      color: AppColors.textPrimary,
                    ).copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroBackdrop extends StatelessWidget {
  const _HeroBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.bgRoomDeep.withValues(alpha: 0.35),
            AppColors.bgRoomDeep.withValues(alpha: 0.7),
            AppColors.bgRoomDeep,
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: Assets.images.mainMenuBg.image(
        fit: BoxFit.cover,
        alignment: const Alignment(-0.5, -0.3),
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Every rank from 6 to ace, spreading from one stack into a fan.
class _HandFan extends StatelessWidget {
  const _HandFan();

  static const double _maxAngle = 0.56;

  /// Pivot below the card center, in card heights: the player's wrist.
  static const double _pivot = 1.15;

  @override
  Widget build(BuildContext context) {
    const ranks = CardRank.values;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = math
              .min(112, constraints.maxWidth / 3.6)
              .toDouble();
          final cardHeight = cardWidth * 164 / 120;
          return RevealOnce(
            duration: const Duration(milliseconds: 1100),
            builder: (context, animation, _) {
              // Waits for the page to finish opening.
              final spread = animation.drive(
                CurveTween(
                  curve: const Interval(0.25, 1, curve: Curves.easeOutBack),
                ),
              );
              return SizedBox(
                width: constraints.maxWidth,
                height: cardHeight * 1.32,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    for (final (index, rank) in ranks.indexed)
                      AnimatedBuilder(
                        animation: spread,
                        builder: (context, child) => Transform.rotate(
                          angle:
                              (index / (ranks.length - 1) * 2 - 1) *
                              _maxAngle *
                              spread.value,
                          origin: Offset(0, cardHeight * _pivot),
                          child: child,
                        ),
                        child: GuideCard(
                          card: PlayingCard(
                            suit: CardSuit.values[index % 4],
                            rank: rank,
                          ),
                          width: cardWidth,
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
