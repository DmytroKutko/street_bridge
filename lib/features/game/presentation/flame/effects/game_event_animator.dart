import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/effects/card_flight_director.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Translates a batch of authoritative [TurnEvent]s into sequential Flame card
/// flights, particles, deck reshuffle bounces, and Bridge! celebrations.
void dispatchTurnEventAnimations({
  required List<TurnEvent> events,
  required int viewerSeatIndex,
  required TableLayoutMetrics metrics,
  required CardFlightDirector director,
  required Vector2 Function(int seatIndex) anchorForSeat,
  required Vector2 Function(PlayingCard card) anchorForLocalCard,
  required VoidCallback onDiscardLanded,
  required VoidCallback onDeckReshuffled,
}) {
  var bridgeCelebrated = false;
  for (final event in events) {
    switch (event) {
      case CardsPlayedEvent():
        final isLocal = event.seatIndex == viewerSeatIndex;
        director.playSequentialCardPlay(
          cards: event.cards,
          sourceAnchorForCard: (card) => isLocal
              ? anchorForLocalCard(card)
              : anchorForSeat(event.seatIndex),
          discardAnchor: metrics.discardPos,
          cardSize: metrics.discardCardSize,
          onCardLanded: onDiscardLanded,
        );
        if (event.consecutiveSameRankCount >= 4 && !bridgeCelebrated) {
          bridgeCelebrated = true;
          director.playBridgeCelebration(metrics.discardPos);
        }
      case CardDrawnEvent():
        director.playSequentialDraw(
          count: event.count,
          deckAnchor: metrics.drawDeckPos,
          targetAnchor: anchorForSeat(event.seatIndex),
          cardSize: event.seatIndex == viewerSeatIndex
              ? metrics.handCardSize
              : metrics.opponentCardSize,
          isPenalty: !event.voluntary,
        );
      case PenaltyAppliedEvent():
        if (event.drawCount > 0) {
          director.playSequentialDraw(
            count: event.drawCount,
            deckAnchor: metrics.drawDeckPos,
            targetAnchor: anchorForSeat(event.targetSeatIndex),
            cardSize: event.targetSeatIndex == viewerSeatIndex
                ? metrics.handCardSize
                : metrics.opponentCardSize,
            isPenalty: true,
          );
        }
      case DeckReshuffledEvent():
        onDeckReshuffled();
        director.playDeckReshuffleBurst(metrics.drawDeckPos);
      case RoundEndedEvent():
        if (event.reason == RoundEndReason.bridge && !bridgeCelebrated) {
          bridgeCelebrated = true;
          director.playBridgeCelebration(metrics.discardPos);
        }
      case TurnPassedEvent() ||
          MatchEndedEvent() ||
          RoundContinueUpdatedEvent() ||
          RoundStartedEvent():
        break;
    }
  }
}
