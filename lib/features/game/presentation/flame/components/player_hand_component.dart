import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:street_bridge/features/game/domain/entities/draft_turn_state.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_component.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Manages the local player's interactive bottom fanned hand with smooth
/// `180ms` fan reflow, subtle selection lift, and natural left-to-right
/// fan z-order so selected cards never obscure neighboring cards' ranks or suits.
final class PlayerHandComponent extends Component {
  PlayerHandComponent({
    required this.assets,
    required TableLayoutMetrics metrics,
    this.onCardTapped,
  }) : super(priority: 30) {
    _metrics = metrics;
  }

  final TableAssets assets;
  final void Function(PlayingCard card)? onCardTapped;

  late TableLayoutMetrics _metrics;
  final Map<String, ProceduralCardComponent> _cardsByKey =
      <String, ProceduralCardComponent>{};
  List<PlayingCard> _orderedHand = const <PlayingCard>[];
  DraftTurnState _draftTurn = const DraftTurnState();
  bool _isMyTurn = false;

  void updateLayout(TableLayoutMetrics metrics) {
    _metrics = metrics;
    _relayoutFan(instant: true);
  }

  /// Synchronizes hand cards and local draft highlights with smooth `MoveEffect` reflow.
  void syncHand({
    required List<PlayingCard> hand,
    required DraftTurnState draftTurn,
    required bool isMyTurn,
  }) {
    _orderedHand = hand;
    _draftTurn = draftTurn;
    _isMyTurn = isMyTurn;

    final nextKeys = {for (final card in hand) card.cardKey};

    final previousKeys = _cardsByKey.keys.toSet();
    final handChanged =
        previousKeys.length != nextKeys.length ||
        !previousKeys.containsAll(nextKeys);
    if (handChanged) {
      for (final comp in _cardsByKey.values) {
        comp.clearHover();
      }
    }

    // Remove cards that left the hand.
    final removedKeys = _cardsByKey.keys
        .where((key) => !nextKeys.contains(key))
        .toList(growable: false);
    for (final key in removedKeys) {
      _cardsByKey.remove(key)?.removeFromParent();
    }

    // Add newly arrived cards starting gently from the draw deck / hand center.
    for (final card in hand) {
      if (!_cardsByKey.containsKey(card.cardKey)) {
        final comp = ProceduralCardComponent(
          card: card,
          cardSize: _metrics.handCardSize,
          suitSvg: assets.suitSvgs[card.suit],
          onCardTapped: onCardTapped,
          position: Vector2(_metrics.handCenter.x, _metrics.handCenter.y + 42),
        );
        _cardsByKey[card.cardKey] = comp;
        addNow(comp);
      }
    }

    _relayoutFan(instant: false);
  }

  /// Returns the current world-space anchor of [card] (or hand center fallback).
  Vector2 anchorForCard(PlayingCard card) {
    final comp = _cardsByKey[card.cardKey];
    return comp != null ? comp.position.clone() : _metrics.handCenter.clone();
  }

  void _relayoutFan({required bool instant}) {
    final count = _orderedHand.length;
    if (count == 0) return;

    final cardW = _metrics.handCardSize.x;
    final idealStep =
        cardW *
        (_metrics.isPhone
            ? 0.72
            : _metrics.isPortrait
            ? 0.76
            : 0.78);
    final minStep = _metrics.isPhone
        ? 26.0
        : _metrics.isPortrait
        ? 32.0
        : 34.0;
    final maxStep = count > 1
        ? (_metrics.handMaxSpreadWidth - cardW) / (count - 1)
        : 0.0;
    final step = count > 1
        ? math.min(idealStep, math.max(minStep, maxStep))
        : 0.0;
    final totalSpan = step * (count - 1);
    final maxFanAngle = count > 1 ? math.min(0.20, count * 0.024) : 0.0;

    for (var i = 0; i < count; i += 1) {
      final card = _orderedHand[i];
      final comp = _cardsByKey[card.cardKey];
      if (comp == null) continue;

      final t = count == 1 ? 0.5 : i / (count - 1);
      final centered = (t - 0.5) * 2.0; // -1 .. +1
      final isSelected = _draftTurn.isSelected(card);
      final isPlayable = _isMyTurn && _draftTurn.isSelectableNext(card);
      final isDimmed = _isMyTurn && !isSelected && !isPlayable;
      final orderBadge = _draftTurn.orderOf(card);

      final x = _metrics.handCenter.x - totalSpan * 0.5 + i * step;
      final arcDrop = (centered * centered) * (_metrics.isPhone ? 10.0 : 14.0);
      final selectLift = isSelected ? -_metrics.handSelectedLift : 0.0;
      final y = _metrics.handCenter.y + arcDrop + selectLift;
      final angle = centered * maxFanAngle * 0.5;

      // Preserve natural left-to-right fan z-order even when selected so
      // neighboring cards' top-left rank/suit corners stay readable and tappable.
      comp
        ..priority = 10 + i
        ..updateVisuals(
          playable: isPlayable,
          selected: isSelected,
          dimmed: isDimmed,
          badge: orderBadge,
          newSize: _metrics.handCardSize,
        )
        ..animateToSlot(Vector2(x, y), angle, instant: instant);
    }
  }
}
