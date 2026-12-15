import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';

/// Compact Midnight Club HUD pill showing a player's name, connection dot,
/// card count, cumulative match score (`/ 125`), and table losses (`L:X`).
class PlayerScorePill extends StatelessWidget {
  const PlayerScorePill({
    required this.displayName,
    required this.cardCount,
    required this.matchScore,
    required this.tableLosses,
    required this.isActiveTurn,
    required this.isConnected,
    this.isBot = false,
    this.isSelf = false,
    this.compact = false,
    this.turnBadgeLabel,
    super.key,
  });

  final String displayName;
  final int cardCount;
  final int matchScore;
  final int tableLosses;
  final bool isActiveTurn;
  final bool isConnected;

  /// Server-driven bot seat: shows a robot icon instead of the status dot.
  final bool isBot;
  final bool isSelf;
  final bool compact;
  final String? turnBadgeLabel;

  @override
  Widget build(BuildContext context) {
    final borderColor = isActiveTurn
        ? AppColors.accentNeonCyan
        : AppColors.borderHud;
    final stats = {
      'score': '$matchScore',
      'losses': '$tableLosses',
      'cards': '$cardCount',
    };
    final statsLine = switch ((isSelf, compact)) {
      (true, true) => 'game.pill_self_compact'.tr(namedArgs: stats),
      (true, false) => 'game.pill_self_full'.tr(namedArgs: stats),
      (false, true) => 'game.pill_other_compact'.tr(namedArgs: stats),
      (false, false) => 'game.pill_other_full'.tr(
        namedArgs: {
          ...stats,
          'cards': 'game.cards_short'.plural(cardCount, name: 'count'),
        },
      ),
    };

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surfaceHud.withValues(alpha: 0.94),
        shape: PixelNotchedBorder(
          borderColor: borderColor,
          strokeWidth: isActiveTurn
              ? AppSpacing.pixelStroke
              : AppSpacing.pixelStrokeSm,
          notchSize: AppSpacing.pixelNotchSm,
          glowColor: isActiveTurn
              ? AppColors.accentNeonCyan.withValues(alpha: 0.45)
              : null,
          glowBlurSigma: isActiveTurn ? 10 : 0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
          vertical: compact ? 6 : 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isBot)
                      BotIcon(
                        semanticsLabel: 'lobby.bot_label'.tr(),
                        size: compact ? 12 : 14,
                      )
                    else
                      PlayerStatusDot(
                        kind: isConnected
                            ? StatusDotKind.online
                            : StatusDotKind.warning,
                        size: compact ? 7 : 8,
                      ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: _ShrinkingLine(
                        isSelf && !compact
                            ? 'game.you_suffix'.tr(
                                namedArgs: {'name': displayName},
                              )
                            : displayName,
                        style: AppTypography.gameHud(
                          fontSize: compact ? 12.5 : 14.5,
                          color: AppColors.textLight,
                        ),
                      ),
                    ),
                  ],
                ),
                if (turnBadgeLabel != null)
                  _TurnTagChip(label: turnBadgeLabel!, isMyTurn: isActiveTurn),
              ],
            ),
            const SizedBox(height: 3),
            _ShrinkingLine(
              statsLine,
              style: AppTypography.mono(
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line that shrinks a little when space is tight, then ellipsizes.
class _ShrinkingLine extends StatelessWidget {
  const _ShrinkingLine(this.text, {required this.style});

  final String text;
  final TextStyle style;

  static const double _minScale = 0.85;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth / _minScale,
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ),
    );
  }
}

class _TurnTagChip extends StatelessWidget {
  const _TurnTagChip({required this.label, required this.isMyTurn});

  final String label;
  final bool isMyTurn;

  @override
  Widget build(BuildContext context) {
    final accent = isMyTurn ? AppColors.accentNeonCyan : AppColors.borderHud;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isMyTurn ? AppColors.surfaceButtonHover : AppColors.bgPanelDark,
        border: Border.all(color: accent, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.gameStatus(
            fontSize: 10,
            color: isMyTurn
                ? AppColors.accentNeonTube
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
