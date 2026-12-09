import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/flame/components/discard_pile_component.dart';
import 'package:street_bridge/features/game/presentation/flame/components/draw_deck_component.dart';
import 'package:street_bridge/features/game/presentation/flame/components/opponent_hand_component.dart';
import 'package:street_bridge/features/game/presentation/flame/components/player_hand_component.dart';
import 'package:street_bridge/features/game/presentation/flame/components/table_background_component.dart';
import 'package:street_bridge/features/game/presentation/flame/effects/card_flight_director.dart';
import 'package:street_bridge/features/game/presentation/flame/effects/game_event_animator.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Interactive Midnight Club Flame canvas for Street Bridge gameplay.
///
/// Strictly presentation-only: renders the responsive table, procedural hand,
/// opponent fans, draw/discard piles, and smooth sequential card flights driven
/// by [GameState] snapshots via [syncState].
final class StreetBridgeGame extends FlameGame {
  StreetBridgeGame({
    required this.audioService,
    this.onCardTapped,
    this.onDrawDeckTapped,
  });

  final AudioService audioService;
  final void Function(PlayingCard card)? onCardTapped;
  final VoidCallback? onDrawDeckTapped;

  late TableAssets _assets;
  late TableLayoutMetrics _metrics;
  late TableBackgroundComponent _background;
  late DrawDeckComponent _drawDeck;
  late DiscardPileComponent _discardPile;
  late PlayerHandComponent _playerHand;
  late CardFlightDirector _flightDirector;
  final Map<OpponentSlot, OpponentHandComponent> _opponentHands =
      <OpponentSlot, OpponentHandComponent>{};

  bool _isSceneReady = false;
  GameState? _pendingState;
  int _lobbyPlayerCount = 0;
  int _lastEventBatchId = 0;
  int? _lastRoundNumber;
  String? _lastMatchId;
  Map<int, OpponentSlot> _seatToSlot = const <int, OpponentSlot>{};

  @override
  Color backgroundColor() => AppColors.bgRoomDeep;

  TableLayoutMetrics get layoutMetrics => _metrics;

  int get activeFlyingCardCount =>
      _isSceneReady ? _flightDirector.activeFlyingCardCount : 0;

  int get queuedFlightCount =>
      _isSceneReady ? _flightDirector.queuedFlightCount : 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Clear Flame's default prefixes so `flutter_gen` paths load verbatim.
    images.prefix = '';
    assets.prefix = '';

    _metrics = TableLayoutMetrics.compute(size);
    _assets = await TableAssets.load(this);

    _background = TableBackgroundComponent(assets: _assets, metrics: _metrics);
    _drawDeck = DrawDeckComponent(
      assets: _assets,
      metrics: _metrics,
      onDrawDeckTapped: onDrawDeckTapped,
    );
    _discardPile = DiscardPileComponent(assets: _assets, metrics: _metrics);
    _playerHand = PlayerHandComponent(
      assets: _assets,
      metrics: _metrics,
      onCardTapped: onCardTapped,
    );
    _flightDirector = CardFlightDirector(
      assets: _assets,
      audioService: audioService,
    );

    await add(_background);
    for (final slot in OpponentSlot.values) {
      final opponent = OpponentHandComponent(
        slot: slot,
        assets: _assets,
        metrics: _metrics,
      );
      _opponentHands[slot] = opponent;
      await add(opponent);
    }
    await addAll([_drawDeck, _discardPile, _playerHand, _flightDirector]);

    _isSceneReady = true;
    _background.setPlayerCount(_lobbyPlayerCount);
    if (_pendingState != null) {
      final queued = _pendingState!;
      _pendingState = null;
      syncState(queued);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _metrics = TableLayoutMetrics.compute(size);
    if (!_isSceneReady) return;

    _background.updateLayout(_metrics);
    _drawDeck.updateLayout(_metrics);
    _discardPile.updateLayout(_metrics);
    _playerHand.updateLayout(_metrics);
    for (final opponent in _opponentHands.values) {
      opponent.updateLayout(_metrics);
    }
  }

  /// Updates the table scene artwork while in Lobby before a match begins.
  void setLobbyPlayerCount(int count) {
    _lobbyPlayerCount = count;
    if (_isSceneReady) {
      _background.setPlayerCount(count);
    }
  }

  /// Synchronizes the Flame scene and sequential card animations from [state].
  void syncState(GameState state) {
    if (!_isSceneReady) {
      _pendingState = state;
      return;
    }

    final mpView = state.playerView;
    if (mpView == null) {
      _clearMatchVisuals(state);
      return;
    }

    final view = mpView.view;
    _background.setPlayerCount(view.players.length);
    _syncOpponents(view);

    final isMatchVisible =
        state.status == GameStatus.active ||
        state.status == GameStatus.paused ||
        state.status == GameStatus.finished;

    _drawDeck.updateDeckState(
      cardCount: view.drawDeckCount,
      visible: isMatchVisible,
      drawable: state.canDraw && state.status == GameStatus.active,
    );
    _discardPile.updateDiscardState(
      topCard: view.topDiscardCard,
      activeSuit: view.activeSuit,
      topRank: view.topRank,
      consecutiveSameRankCount: view.consecutiveSameRankCount,
      visible: isMatchVisible,
    );

    final isNewMatch = _lastMatchId != mpView.matchId;
    final isNewRound =
        view.roundNumber != null && view.roundNumber != _lastRoundNumber;
    if (isMatchVisible && (isNewMatch || isNewRound)) {
      _lastMatchId = mpView.matchId;
      _lastRoundNumber = view.roundNumber;
      _triggerRoundDeal();
    }

    if (state.eventBatchId != _lastEventBatchId &&
        state.latestEvents.isNotEmpty) {
      _lastEventBatchId = state.eventBatchId;
      dispatchTurnEventAnimations(
        events: state.latestEvents,
        viewerSeatIndex: view.viewerSeatIndex,
        metrics: _metrics,
        director: _flightDirector,
        anchorForSeat: (seatIdx) =>
            _anchorForSeat(seatIdx, view.viewerSeatIndex),
        anchorForLocalCard: _playerHand.anchorForCard,
        onDiscardLanded: _discardPile.pulseLanding,
        onDeckReshuffled: _drawDeck.triggerReshufflePulse,
      );
    }

    _playerHand.syncHand(
      hand: view.hand,
      draftTurn: state.draftTurn,
      isMyTurn: state.isMyTurn && state.status == GameStatus.active,
    );
  }

  void _clearMatchVisuals(GameState state) {
    _drawDeck.updateDeckState(cardCount: 0, visible: false, drawable: false);
    _discardPile.updateDiscardState(
      topCard: null,
      activeSuit: null,
      topRank: null,
      consecutiveSameRankCount: 0,
      visible: false,
    );
    _playerHand.syncHand(
      hand: const <PlayingCard>[],
      draftTurn: state.draftTurn,
      isMyTurn: false,
    );
    for (final opp in _opponentHands.values) {
      opp.updateOpponentState(
        cardCount: 0,
        isActiveTurn: false,
        visible: false,
      );
    }
  }

  void _syncOpponents(SanitizedPlayerView view) {
    _seatToSlot = computeOpponentSlots(view.players, view.viewerSeatIndex);
    final usedSlots = <OpponentSlot>{};
    for (final seat in view.players) {
      final slot = _seatToSlot[seat.seatIndex];
      if (slot == null) continue;
      usedSlots.add(slot);
      _opponentHands[slot]?.updateOpponentState(
        cardCount: seat.cardCount,
        isActiveTurn: view.activeSeatIndex == seat.seatIndex,
        visible: true,
      );
    }
    for (final slot in OpponentSlot.values) {
      if (!usedSlots.contains(slot)) {
        _opponentHands[slot]?.updateOpponentState(
          cardCount: 0,
          isActiveTurn: false,
          visible: false,
        );
      }
    }
  }

  void _triggerRoundDeal() {
    final targets = <Vector2>[
      _metrics.handCenter,
      for (final slot in _seatToSlot.values)
        _metrics.anchorForOpponentSlot(slot),
    ];
    _flightDirector.playSequentialRoundDeal(
      deckAnchor: _metrics.drawDeckPos,
      seatAnchors: targets,
      cardSize: _metrics.handCardSize,
    );
  }

  Vector2 _anchorForSeat(int seatIndex, int viewerSeatIndex) {
    if (seatIndex == viewerSeatIndex) return _metrics.handCenter;
    final slot = _seatToSlot[seatIndex];
    return slot != null
        ? _metrics.anchorForOpponentSlot(slot)
        : _metrics.opponentTopAnchor;
  }

  @override
  void onRemove() {
    if (_isSceneReady) {
      _flightDirector.clearQueued();
      _assets.dispose();
    }
    super.onRemove();
  }
}
