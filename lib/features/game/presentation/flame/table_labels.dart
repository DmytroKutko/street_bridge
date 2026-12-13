import 'package:easy_localization/easy_localization.dart';

/// Localized text drawn by Flame components (the canvas has no
/// `BuildContext`). Resolved lazily so a language switch applies on the next
/// label update.
final class TableLabels {
  const TableLabels({required this.deckCards, required this.bridgeBanner});

  /// Labels translated through `easy_localization`.
  const TableLabels.localized()
    : deckCards = _localizedDeckCards,
      bridgeBanner = _localizedBridgeBanner;

  /// Upper-case draw deck label, e.g. `21 CARDS`.
  final String Function(int count) deckCards;

  /// Floating banner shown on a four-of-a-kind round end.
  final String Function() bridgeBanner;

  static String _localizedDeckCards(int count) =>
      'game.cards_short'.plural(count, name: 'count').toUpperCase();

  static String _localizedBridgeBanner() => 'game.bridge_banner'.tr();
}
