import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_svg/flame_svg.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Preloaded sprite and vector suit assets shared across all Flame components.
///
/// Requires `game.images.prefix = ''` and `game.assets.prefix = ''` so `flutter_gen`
/// asset paths (`assets/images/...`, `assets/cards/...`) load without double-prefixing.
final class TableAssets {
  TableAssets({
    required this.suitSvgs,
    this.roomBg,
    this.tableEmpty,
    this.table2Players,
    this.table3Players,
    this.table4Players,
    this.cardBack,
    this.cardDeck,
  });

  final Sprite? roomBg;
  final Sprite? tableEmpty;
  final Sprite? table2Players;
  final Sprite? table3Players;
  final Sprite? table4Players;
  final Sprite? cardBack;
  final Sprite? cardDeck;
  final Map<CardSuit, Svg> suitSvgs;

  /// Loads all table sprites and suit SVGs once during `StreetBridgeGame.onLoad()`.
  static Future<TableAssets> load(FlameGame game) async {
    Future<Sprite?> safeSprite(String path) async {
      try {
        return await game.loadSprite(path);
      } on Object {
        return null;
      }
    }

    Future<Svg?> safeSvg(String path) async {
      try {
        return await game.loadSvg(path);
      } on Object {
        return null;
      }
    }

    final sprites = await Future.wait<Sprite?>([
      safeSprite(Assets.images.gameRoomBg.path),
      safeSprite(Assets.images.tableEmpty.path),
      safeSprite(Assets.images.table2Players.path),
      safeSprite(Assets.images.table3Players.path),
      safeSprite(Assets.images.table4Players.path),
      safeSprite(Assets.images.cardBack.path),
      safeSprite(Assets.images.cardDeck.path),
    ]);

    final svgs = await Future.wait<Svg?>([
      safeSvg(Assets.cards.suitSpade.path),
      safeSvg(Assets.cards.suitHeart.path),
      safeSvg(Assets.cards.suitDiamond.path),
      safeSvg(Assets.cards.suitClub.path),
    ]);

    final suitMap = <CardSuit, Svg>{};
    if (svgs[0] != null) suitMap[CardSuit.spades] = svgs[0]!;
    if (svgs[1] != null) suitMap[CardSuit.hearts] = svgs[1]!;
    if (svgs[2] != null) suitMap[CardSuit.diamonds] = svgs[2]!;
    if (svgs[3] != null) suitMap[CardSuit.clubs] = svgs[3]!;

    return TableAssets(
      roomBg: sprites[0],
      tableEmpty: sprites[1],
      table2Players: sprites[2],
      table3Players: sprites[3],
      table4Players: sprites[4],
      cardBack: sprites[5],
      cardDeck: sprites[6],
      suitSvgs: Map<CardSuit, Svg>.unmodifiable(suitMap),
    );
  }

  /// Selects the appropriate table scene sprite for [playerCount].
  Sprite? tableForPlayerCount(int playerCount) => switch (playerCount) {
    2 => table2Players ?? tableEmpty,
    3 => table3Players ?? tableEmpty,
    >= 4 => table4Players ?? tableEmpty,
    _ => tableEmpty,
  };

  /// Disposes cached SVG raster textures when the game unmounts.
  void dispose() {
    for (final svg in suitSvgs.values) {
      svg.dispose();
    }
  }
}

/// Helper for synchronously mounting Flame child components without tripping
/// `discarded_futures` on `FutureOr<void>`.
extension ComponentAddNow on Component {
  void addNow(Component child) {
    final result = add(child);
    if (result is Future<void>) {
      unawaited(result);
    }
  }
}
