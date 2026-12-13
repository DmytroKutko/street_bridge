import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/effects/flying_card_component.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_labels.dart';

final class _ScheduledFlight {
  _ScheduledFlight({required this.delayRemaining, required this.action});

  double delayRemaining;
  final VoidCallback action;
}

/// Orchestrates all sequential Flame card flights, particles, floating badges,
/// and synchronized SFX driven deterministically by the Flame `update(dt)` loop.
final class CardFlightDirector extends Component {
  CardFlightDirector({
    required this.assets,
    required this.audioService,
    required this.labels,
  }) : super(priority: 75);

  final TableAssets assets;
  final AudioService audioService;
  final TableLabels labels;

  final List<_ScheduledFlight> _queue = <_ScheduledFlight>[];
  final math.Random _random = math.Random(42);

  /// Current active in-flight [FlyingCardComponent] count (useful for tests & QA).
  int get activeFlyingCardCount =>
      children.whereType<FlyingCardComponent>().length;

  /// Pending queued sequential card flights not yet launched.
  int get queuedFlightCount => _queue.length;

  @override
  void update(double dt) {
    super.update(dt);
    if (_queue.isEmpty) return;

    for (var i = _queue.length - 1; i >= 0; i -= 1) {
      final item = _queue[i];
      if ((item.delayRemaining -= dt) <= 0) {
        _queue.removeAt(i);
        item.action();
      }
    }
  }

  void _schedule(double delaySeconds, VoidCallback action) {
    if (delaySeconds <= 0) {
      action();
      return;
    }
    _queue.add(_ScheduledFlight(delayRemaining: delaySeconds, action: action));
  }

  /// Deals 5 cards sequentially (`~70ms` stagger) from [deckAnchor] to each seat.
  void playSequentialRoundDeal({
    required Vector2 deckAnchor,
    required List<Vector2> seatAnchors,
    required Vector2 cardSize,
    int cardsPerSeat = 5,
  }) {
    var step = 0;
    for (var round = 0; round < cardsPerSeat; round += 1) {
      for (final target in seatAnchors) {
        final delay = step * 0.07;
        step += 1;
        _schedule(delay, () {
          unawaited(audioService.play(GameSfx.cardDeal, volume: 0.45));
          addNow(
            FlyingCardComponent(
              from: deckAnchor,
              to: target,
              cardSize: cardSize * 0.78,
              cardBackSprite: assets.cardBack,
              durationSeconds: 0.24,
              arcHeight: 28,
              startAngle: -0.18,
              endAngle: (_random.nextDouble() - 0.5) * 0.16,
              startScale: 0.72,
              endScale: 0.92,
            ),
          );
        });
      }
    }
  }

  /// Launches [count] sequential draw/penalty cards (`~115ms` stagger) from the
  /// draw deck to [targetAnchor] (local hand OR opponent fan) with `+N` badge.
  void playSequentialDraw({
    required int count,
    required Vector2 deckAnchor,
    required Vector2 targetAnchor,
    required Vector2 cardSize,
    required bool isPenalty,
  }) {
    if (count <= 0) return;

    addNow(
      FloatingDeltaBadgeComponent(
        label: '+$count',
        origin: Vector2(targetAnchor.x, targetAnchor.y - 26),
        accentColor: isPenalty
            ? AppColors.statusError
            : AppColors.accentNeonCyan,
      ),
    );

    final capped = count.clamp(1, 12);
    for (var i = 0; i < capped; i += 1) {
      final delay = i * 0.115;
      _schedule(delay, () {
        unawaited(audioService.play(GameSfx.cardDraw, volume: 0.65));
        addNow(
          FlyingCardComponent(
            from: deckAnchor,
            to: targetAnchor,
            cardSize: cardSize,
            cardBackSprite: assets.cardBack,
            arcHeight: 38,
            startAngle: -0.16 + i * 0.03,
            endAngle: (_random.nextDouble() - 0.5) * 0.14,
            startScale: 0.76,
          ),
        );
      });
    }
  }

  /// Launches each played card sequentially (`~95ms` stagger) from actor anchor
  /// to the discard pile with organic rotation, landing pop, and cyan sparkles.
  void playSequentialCardPlay({
    required List<PlayingCard> cards,
    required Vector2 Function(PlayingCard card) sourceAnchorForCard,
    required Vector2 discardAnchor,
    required Vector2 cardSize,
    VoidCallback? onCardLanded,
  }) {
    for (var i = 0; i < cards.length; i += 1) {
      final card = cards[i];
      final source = sourceAnchorForCard(card);
      final delay = i * 0.095;
      final landingAngle = (_random.nextDouble() * 0.16) - 0.08;

      _schedule(delay, () {
        unawaited(audioService.play(GameSfx.cardPlay, volume: 0.72));
        addNow(
          FlyingCardComponent(
            from: source,
            to: discardAnchor,
            cardSize: cardSize,
            card: card,
            suitSvg: assets.suitSvgs[card.suit],
            durationSeconds: 0.24,
            arcHeight: 32,
            startAngle: -0.1,
            endAngle: landingAngle,
            startScale: 0.94,
            endScale: 1.04,
            onArrived: () {
              onCardLanded?.call();
              _spawnSparkleBurst(
                origin: discardAnchor,
                count: 10,
                colors: const [
                  AppColors.accentNeonCyan,
                  AppColors.accentNeonTube,
                ],
                maxRadius: 54,
              );
            },
          ),
        );
      });
    }
  }

  /// Subtle neon shimmer around the draw deck on `DeckReshuffledEvent`.
  void playDeckReshuffleBurst(Vector2 deckAnchor) {
    _spawnSparkleBurst(
      origin: deckAnchor,
      count: 16,
      colors: const [AppColors.accentNeonCyan, AppColors.accentTextCyan],
      maxRadius: 68,
    );
  }

  /// Bright cyan + gold radial burst and floating `BRIDGE!` banner.
  void playBridgeCelebration(Vector2 discardAnchor) {
    addNow(
      FloatingDeltaBadgeComponent(
        label: labels.bridgeBanner(),
        origin: Vector2(discardAnchor.x, discardAnchor.y - 44),
        accentColor: AppColors.statusWarning,
        durationSeconds: 1.35,
      ),
    );
    _spawnSparkleBurst(
      origin: discardAnchor,
      count: 34,
      colors: const [
        AppColors.accentNeonCyan,
        AppColors.accentNeonTube,
        AppColors.statusWarning,
        AppColors.textLight,
      ],
      maxRadius: 130,
    );
  }

  void _spawnSparkleBurst({
    required Vector2 origin,
    required int count,
    required List<Color> colors,
    required double maxRadius,
  }) {
    final particle = Particle.generate(
      count: count,
      lifespan: 0.52,
      generator: (i) {
        final theta = (i / count) * math.pi * 2 + _random.nextDouble() * 0.35;
        final speed = (0.45 + _random.nextDouble() * 0.55) * maxRadius;
        final color = colors[i % colors.length];
        return AcceleratedParticle(
          position: origin.clone(),
          speed: Vector2(math.cos(theta) * speed, math.sin(theta) * speed),
          acceleration: Vector2(0, 45),
          child: CircleParticle(
            radius: 2.2 + _random.nextDouble() * 2.2,
            paint: Paint()..color = color,
          ),
        );
      },
    );
    addNow(ParticleSystemComponent(particle: particle, priority: 90));
  }

  void clearQueued() {
    _queue.clear();
  }
}
