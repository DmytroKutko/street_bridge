import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Relative table position of an opponent seat clockwise from the local viewer.
enum OpponentSlot { left, top, right }

/// Maps each opponent `seatIndex` to its clockwise [OpponentSlot] matching the
/// illustrated seats in `table_2_players`, `table_3_players`, and `table_4_players`.
Map<int, OpponentSlot> computeOpponentSlots(
  List<SanitizedSeatSummary> players,
  int viewerSeatIndex,
) {
  final orderedSeats = [...players]
    ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
  final viewerPos = orderedSeats.indexWhere(
    (seat) => seat.seatIndex == viewerSeatIndex,
  );
  if (viewerPos < 0 || orderedSeats.length < 2) {
    return const <int, OpponentSlot>{};
  }

  final clockwiseOpponents = <SanitizedSeatSummary>[];
  for (var offset = 1; offset < orderedSeats.length; offset += 1) {
    clockwiseOpponents.add(
      orderedSeats[(viewerPos + offset) % orderedSeats.length],
    );
  }

  // `table_3_players.png` seats opponents at Left + Top (not Left + Right).
  final slots = switch (clockwiseOpponents.length) {
    1 => const [OpponentSlot.top],
    2 => const [OpponentSlot.left, OpponentSlot.top],
    _ => const [OpponentSlot.left, OpponentSlot.top, OpponentSlot.right],
  };

  final result = <int, OpponentSlot>{};
  for (var i = 0; i < clockwiseOpponents.length && i < slots.length; i += 1) {
    result[clockwiseOpponents[i].seatIndex] = slots[i];
  }
  return Map<int, OpponentSlot>.unmodifiable(result);
}

/// Responsive Flame canvas & HUD anchor positions derived directly from the
/// exact normalized felt and character coordinates of the `1024×576` table PNGs.
final class TableLayoutMetrics {
  const TableLayoutMetrics({
    required this.viewportSize,
    required this.isPhone,
    required this.isPortrait,
    required this.tableCenter,
    required this.tableSize,
    required this.tableSpriteTopLeft,
    required this.feltRect,
    required this.tableRimBottomY,
    required this.drawDeckPos,
    required this.drawDeckSize,
    required this.discardPos,
    required this.discardCardSize,
    required this.suitPillPos,
    required this.handCenter,
    required this.handCardSize,
    required this.handSelectedLift,
    required this.handMaxSpreadWidth,
    required this.useStackedActionBar,
    required this.actionBarBottomOffset,
    required this.actionClusterButtonSize,
    required this.opponentCardSize,
    required this.opponentTopAnchor,
    required this.opponentLeftAnchor,
    required this.opponentRightAnchor,
    required this.opponentTopPillBottomY,
    required this.opponentSidePillBottomY,
    required this.opponentSideHeadDistance,
    required this.opponentSidePillInnerInset,
    required this.opponentPillsShareRow,
  });

  factory TableLayoutMetrics.compute(Vector2 viewportSize) {
    final w = math.max<double>(320, viewportSize.x);
    final h = math.max<double>(480, viewportSize.y);
    final isPhone = w < 600;
    final isPortrait = h > w;
    final useStackedActionBar = isPhone || isPortrait;

    // Preserve 120:164 (~0.7317) procedural card aspect ratio everywhere.
    const cardRatio = 120 / 164;
    final handCardW = isPhone
        ? (w * 0.172).clamp(60.0, 72.0)
        : isPortrait
        ? (w * 0.108).clamp(76.0, 90.0)
        : (math.min(w, h * 1.45) * 0.074).clamp(74.0, 92.0);
    final handCardH = handCardW / cardRatio;
    final handSelectedLift = handCardH * selectedLiftRatio;

    final oppCardW = isPhone ? 30.0 : 40.0;
    final oppCardH = oppCardW / cardRatio;

    // On Phone & Tablet Portrait, TurnActionBar sits at the very bottom and
    // the local player's hand sits directly above it so cards gently meet the
    // front edge of the table. On Phone, shift the composition higher so the
    // match fills the vertical viewport evenly without excess empty top wall.
    final actionBarBottomOffset = useStackedActionBar ? 26.0 : 22.0;
    final stackedControlsHeight = isPhone ? 108.0 : 120.0;
    final handCenterY = isPhone
        ? math.min<double>(
            h * 0.74,
            h -
                actionBarBottomOffset -
                stackedControlsHeight -
                handCardH * 0.50,
          )
        : isPortrait
        ? math.min<double>(
            h * 0.78,
            h -
                actionBarBottomOffset -
                stackedControlsHeight -
                handCardH * 0.50,
          )
        : h - handCardH * 0.48 - 22;

    // Position the front wooden rim (`_rimBottomNormY`) so the player's fanned
    // hand subtly overlaps the front rim / table edge on every form factor.
    final handTopY = handCenterY - handCardH * 0.5;
    final targetRimBottomY = isPhone
        ? handTopY + 16.0
        : isPortrait
        ? handTopY + 14.0
        : handTopY + 16.0;

    // The top opponent's pill sits above their head and below the HUD row; a
    // wide landscape window is roomy enough for the pill to share that row.
    final pillHeight = isPhone ? 48.0 : 58.0;
    final topPillGap = isPhone ? 8.0 : 10.0;
    final pillSharesHudRow = !useStackedActionBar && w >= 1120;
    final topPillMinTop = pillSharesHudRow
        ? AppSpacing.xs
        : (isPhone ? 80.0 : 72.0);
    final minTopHeadY = topPillMinTop + pillHeight + topPillGap;

    // Scale `1024×576` table sprite large enough that the local hand gently
    // meets/overlaps the front wooden rim as if seated at the table, but never
    // so tall that a short window leaves no room above the top opponent.
    final preferredSpriteW = isPhone
        ? math.min<double>(w * 2.08, h * 1.02)
        : isPortrait
        ? math.min<double>(w * 1.72, h * 1.12)
        : math.min<double>(w * 1.38, h * 1.88);
    final maxSpriteH =
        (targetRimBottomY - minTopHeadY) / (_rimBottomNormY - _topHeadNormY);
    final spriteH = math.min<double>(
      preferredSpriteW / _spriteAspect,
      maxSpriteH,
    );
    final spriteW = spriteH * _spriteAspect;
    final spriteTop = targetRimBottomY - spriteH * _rimBottomNormY;
    final tableCenterY = spriteTop + spriteH * 0.5;
    final spriteLeft = w * 0.5 - spriteW * 0.5;
    final tableRimBottomY = spriteTop + spriteH * _rimBottomNormY;

    final feltRect = Rect.fromLTWH(
      spriteLeft + spriteW * _feltNormLeft,
      spriteTop + spriteH * _feltNormTop,
      spriteW * _feltNormWidth,
      spriteH * _feltNormHeight,
    );

    // Both piles shrink with the felt on tiny windows so they never overlap.
    final discardCardW = math.min<double>(
      feltRect.width * 0.38,
      isPhone
          ? (handCardW * 0.90).clamp(56.0, 65.0)
          : (handCardW * 0.90).clamp(68.0, 84.0),
    );
    final discardCardH = discardCardW / cardRatio;

    // Anchor Draw Deck strictly inside the lower-left blue felt on all screens.
    final drawDeckW = math.min<double>(
      feltRect.width * 0.28,
      isPhone
          ? (feltRect.width * 0.21).clamp(40.0, 50.0)
          : (feltRect.width * 0.165).clamp(52.0, 68.0),
    );
    final drawDeckH = drawDeckW * 0.86;
    final drawDeckPos = Vector2(
      feltRect.left + feltRect.width * (isPhone ? 0.24 : 0.20),
      feltRect.top + feltRect.height * (isPhone ? 0.56 : 0.64),
    );

    // Anchor Discard Pile comfortably inside upper-center/right felt with clear
    // separation from both the top seated character and the lower-left draw deck.
    final discardPos = Vector2(
      feltRect.left + feltRect.width * (isPhone ? 0.57 : 0.56),
      feltRect.top + feltRect.height * (isPhone ? 0.43 : 0.40),
    );

    // Used only when a Jack declares an active suit (displayed cleanly under
    // the discard card on the blue felt).
    final suitPillPos = Vector2(
      discardPos.x,
      discardPos.y + discardCardH * 0.5 + 18,
    );

    // Landscape Tablet & Desktop dock one 2×2 TurnActionBar cluster at the
    // bottom-right (TurnActionBar: right inset `lg`, column gap `xs`); the
    // hand keeps clear of it by shrinking and, only when needed, sliding left.
    final actionClusterButtonSize = useStackedActionBar
        ? Vector2.zero()
        : Vector2((w * 0.12).clamp(196.0, 220.0), w >= 1600 ? 64.0 : 58.0);
    final handRightLimit = useStackedActionBar
        ? w
        : w -
              AppSpacing.lg -
              actionClusterButtonSize.x * 2 -
              AppSpacing.xs -
              AppSpacing.md;
    final handMaxSpread = isPhone
        ? w * 0.92
        : isPortrait
        ? w * 0.84
        : math.min<double>(
            math.min<double>(w * 0.54, 680),
            handRightLimit - AppSpacing.lg,
          );
    final handCenterX = useStackedActionBar
        ? w * 0.5
        : math.min<double>(w * 0.5, handRightLimit - handMaxSpread * 0.5);

    // Card flight anchors aligned directly to the illustrated characters' hands.
    final opponentTopAnchor = Vector2(
      spriteLeft + spriteW * 0.500,
      spriteTop + spriteH * 0.315,
    );
    final opponentLeftAnchor = Vector2(
      spriteLeft + spriteW * 0.365,
      spriteTop + spriteH * 0.455,
    );
    final opponentRightAnchor = Vector2(
      spriteLeft + spriteW * 0.635,
      spriteTop + spriteH * 0.455,
    );

    // Opponent info pills hang right above the illustrated heads.
    final opponentTopPillBottomY =
        spriteTop + spriteH * _topHeadNormY - topPillGap;
    final opponentSidePillBottomY =
        spriteTop + spriteH * _sideHeadNormY - (isPhone ? 6 : 8);

    return TableLayoutMetrics(
      viewportSize: Vector2(w, h),
      isPhone: isPhone,
      isPortrait: isPortrait,
      tableCenter: Vector2(w * 0.5, tableCenterY),
      tableSize: Vector2(spriteW, spriteH),
      tableSpriteTopLeft: Vector2(spriteLeft, spriteTop),
      feltRect: feltRect,
      tableRimBottomY: tableRimBottomY,
      drawDeckPos: drawDeckPos,
      drawDeckSize: Vector2(drawDeckW, drawDeckH),
      discardPos: discardPos,
      discardCardSize: Vector2(discardCardW, discardCardH),
      suitPillPos: suitPillPos,
      handCenter: Vector2(handCenterX, handCenterY),
      handCardSize: Vector2(handCardW, handCardH),
      handSelectedLift: handSelectedLift,
      handMaxSpreadWidth: handMaxSpread,
      useStackedActionBar: useStackedActionBar,
      actionBarBottomOffset: actionBarBottomOffset,
      actionClusterButtonSize: actionClusterButtonSize,
      opponentCardSize: Vector2(oppCardW, oppCardH),
      opponentTopAnchor: opponentTopAnchor,
      opponentLeftAnchor: opponentLeftAnchor,
      opponentRightAnchor: opponentRightAnchor,
      opponentTopPillBottomY: opponentTopPillBottomY,
      opponentSidePillBottomY: opponentSidePillBottomY,
      opponentSideHeadDistance: spriteW * _sideHeadNormDx,
      opponentSidePillInnerInset: spriteW * _topFigureNormDx,
      opponentPillsShareRow:
          opponentSidePillBottomY - opponentTopPillBottomY < pillHeight + 2,
    );
  }

  /// Normalized blue felt oval bounds inside all `1024×576` `table_*.png` sprites.
  static const double _spriteAspect = 1024 / 576;
  static const double _feltNormLeft = 0.354;
  static const double _feltNormWidth = 0.292;
  static const double _feltNormTop = 0.354;
  static const double _feltNormHeight = 0.415;
  static const double _rimBottomNormY = 0.825;

  /// Normalized head tops, the side heads' distance from the table axis, and
  /// half the width of the top opponent's hood and cards (same sprites).
  static const double _topHeadNormY = 0.174;
  static const double _sideHeadNormY = 0.307;
  static const double _sideHeadNormDx = 0.175;
  static const double _topFigureNormDx = 0.025;

  /// Subtle selected hand card vertical lift ratio (natural fan z-order keeps
  /// neighboring cards readable without needing an exaggerated lift).
  static const double selectedLiftRatio = 0.22;

  final Vector2 viewportSize;
  final bool isPhone;
  final bool isPortrait;
  final Vector2 tableCenter;
  final Vector2 tableSize;
  final Vector2 tableSpriteTopLeft;
  final Rect feltRect;
  final double tableRimBottomY;
  final Vector2 drawDeckPos;
  final Vector2 drawDeckSize;
  final Vector2 discardPos;
  final Vector2 discardCardSize;
  final Vector2 suitPillPos;
  final Vector2 handCenter;
  final Vector2 handCardSize;
  final double handSelectedLift;
  final double handMaxSpreadWidth;
  final bool useStackedActionBar;
  final double actionBarBottomOffset;

  /// Per-button size of the Landscape/Desktop 2×2 TurnActionBar cluster
  /// (zero when [useStackedActionBar]); the hand is laid out to avoid it.
  final Vector2 actionClusterButtonSize;
  final Vector2 opponentCardSize;
  final Vector2 opponentTopAnchor;
  final Vector2 opponentLeftAnchor;
  final Vector2 opponentRightAnchor;
  final double opponentTopPillBottomY;
  final double opponentSidePillBottomY;

  /// Distance from the table axis to the center of each side opponent's head;
  /// each side pill is centered on its own one.
  final double opponentSideHeadDistance;

  /// Distance from the table axis a side pill must keep, so that a long name
  /// never covers the top opponent's face or cards.
  final double opponentSidePillInnerInset;

  /// True when the table is too small to fit the top pill above the side ones,
  /// so all three have to stand side by side.
  final bool opponentPillsShareRow;

  Vector2 anchorForOpponentSlot(OpponentSlot slot) => switch (slot) {
    OpponentSlot.top => opponentTopAnchor,
    OpponentSlot.left => opponentLeftAnchor,
    OpponentSlot.right => opponentRightAnchor,
  };
}
