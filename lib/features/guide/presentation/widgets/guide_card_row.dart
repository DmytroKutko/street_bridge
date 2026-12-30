import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/presentation/widgets/card_names.dart';
import 'package:street_bridge/features/guide/presentation/widgets/reveal_once.dart';

/// Cards of one move, put down one after another when the row scrolls into
/// view and shrunk together when they do not fit.
class GuideCardRow extends StatelessWidget {
  const GuideCardRow({
    required this.cards,
    this.cardWidth = 64,
    this.showOrder = true,
    super.key,
  });

  final List<PlayingCard> cards;
  final double cardWidth;

  /// Numbers the cards like the selection badges in the game.
  final bool showOrder;

  static const double _gap = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final numbered = showOrder && cards.length > 1;
    return Semantics(
      label: cardNames(cards),
      excludeSemantics: true,
      child: Padding(
        // Room for the order badges, which overhang the cards.
        padding: EdgeInsets.only(top: numbered ? AppSpacing.xs : 0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final gaps = _gap * (cards.length - 1);
            final width = math.min(
              cardWidth,
              (constraints.maxWidth - gaps) / cards.length,
            );
            return RevealOnce(
              duration: Duration(milliseconds: 260 + 140 * cards.length),
              builder: (context, animation, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (index, card) in cards.indexed) ...[
                    if (index > 0) const SizedBox(width: _gap),
                    _LaidCard(
                      animation: animation.drive(
                        CurveTween(
                          curve: Interval(
                            index / (cards.length + 1),
                            (index + 2) / (cards.length + 1),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                      ),
                      child: GuideCard(
                        card: card,
                        width: width,
                        orderBadge: numbered ? index + 1 : null,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Procedural card whose indices ignore the system text size, because the
/// card itself does not grow with it.
class GuideCard extends StatelessWidget {
  const GuideCard({
    required this.card,
    required this.width,
    this.orderBadge,
    super.key,
  });

  final PlayingCard card;
  final double width;
  final int? orderBadge;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: ProceduralCardWidget(
        rankLabel: card.rank.wireValue,
        suitWire: card.suit.wireValue,
        width: width,
        orderBadge: orderBadge,
      ),
    );
  }
}

class _LaidCard extends StatelessWidget {
  const _LaidCard({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0.25, -0.3),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}
