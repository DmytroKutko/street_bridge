import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/widgets/card_names.dart';
import 'package:street_bridge/features/game/presentation/widgets/declared_suit_badge.dart';
import 'package:street_bridge/features/game/presentation/widgets/mini_card.dart';

/// Who made the last card play and which cards they put down, in play order.
///
/// A passive tooltip-like panel: it never takes pointers (the caller wraps it
/// in `IgnorePointer`) and calls [onExpired] after [duration].
class LastMovePanel extends StatefulWidget {
  const LastMovePanel({
    required this.move,
    required this.player,
    required this.isViewer,
    required this.onExpired,
    this.duration = const Duration(seconds: 5),
    super.key,
  });

  /// Null when the play behind the top discard card was not received (e.g.
  /// it happened while reconnecting).
  final CardsPlayedEvent? move;
  final SanitizedSeatSummary? player;
  final bool isViewer;
  final VoidCallback onExpired;
  final Duration duration;

  @override
  State<LastMovePanel> createState() => _LastMovePanelState();
}

class _LastMovePanelState extends State<LastMovePanel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onExpired);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String? get _playerLabel {
    final player = widget.player;
    if (player == null) return null;
    return widget.isViewer
        ? 'game.you_suffix'.tr(namedArgs: {'name': player.displayName})
        : player.displayName;
  }

  @override
  Widget build(BuildContext context) {
    final move = widget.move;
    final playerLabel = _playerLabel;
    final declared = move?.declaredSuit;
    final semanticsLabel = move == null || playerLabel == null
        ? 'game.last_move.unknown'.tr()
        : [
            'game.last_move.semantics'.tr(
              namedArgs: {
                'player': playerLabel,
                'cards': cardNames(move.cards),
              },
            ),
            if (declared != null)
              'game.declared_suit'.tr(namedArgs: {'suit': suitName(declared)}),
          ].join('. ');

    return Semantics(
      identifier: 'game_last_move_panel',
      container: true,
      liveRegion: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: PixelPanel(
            borderColor: AppColors.accentNeonCyan,
            backgroundColor: AppColors.bgPanelDark.withValues(alpha: 0.96),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'game.last_move.title'.tr().toUpperCase(),
                  style: AppTypography.mono(
                    fontSize: 10,
                    color: AppColors.accentNeonTube,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (move == null || playerLabel == null)
                  Text(
                    'game.last_move.unknown'.tr(),
                    style: AppTypography.gameStatus(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  )
                else ...[
                  _PlayerLine(
                    label: playerLabel,
                    isBot: widget.player?.isBot ?? false,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _MoveCards(move: move),
                ],
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 140.ms);
  }
}

class _PlayerLine extends StatelessWidget {
  const _PlayerLine({required this.label, required this.isBot});

  final String label;
  final bool isBot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isBot) ...[
          BotIcon(semanticsLabel: 'lobby.bot_label'.tr(), size: 14),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: AppTypography.gameStatus(color: AppColors.textLight),
            ),
          ),
        ),
      ],
    );
  }
}

class _MoveCards extends StatelessWidget {
  const _MoveCards({required this.move});

  final CardsPlayedEvent move;

  @override
  Widget build(BuildContext context) {
    final declared = move.declaredSuit;
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final card in move.cards) MiniCard(card: card, scale: 1.2),
        if (declared != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            'game.last_move.declared'.tr(),
            style: AppTypography.mono(fontSize: 11),
          ),
          DeclaredSuitBadge(suit: declared, size: 24),
        ],
      ],
    );
  }
}
