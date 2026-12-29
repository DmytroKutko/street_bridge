import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_icon_button.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_basics_chapters.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_hero.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_scoring_chapters.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_scroll_keys.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_special_chapters.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Full-screen player guide: the rules of Street Bridge as one scrolling post.
class GameGuideScreen extends StatefulWidget {
  const GameGuideScreen({super.key});

  @override
  State<GameGuideScreen> createState() => _GameGuideScreenState();
}

class _GameGuideScreenState extends State<GameGuideScreen> {
  final ScrollController _controller = ScrollController();

  /// Table size of the 7 and ace examples; 3 shows both a partial and a full
  /// round of skips.
  int _seatCount = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setSeatCount(int count) => setState(() => _seatCount = count);

  @override
  Widget build(BuildContext context) {
    void close() => context.go(AppRoutes.menu);
    final chapters = <Widget>[
      const GuideHero(),
      const GoalChapter(),
      const TurnChapter(),
      const OverviewChapter(),
      const SixChapter(),
      SevenChapter(seatCount: _seatCount, onSeatCountChanged: _setSeatCount),
      const EightChapter(),
      AceChapter(seatCount: _seatCount, onSeatCountChanged: _setSeatCount),
      const JackChapter(),
      const BridgeChapter(),
      const PointsChapter(),
      const LimitChapter(),
      _GuideEnd(onClose: close),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgRoomDeep,
      body: SafeArea(
        bottom: false,
        child: GuideScrollKeys(
          controller: _controller,
          onClose: close,
          child: Column(
            children: [
              _GuideTopBar(onClose: close),
              Expanded(
                child: Semantics(
                  identifier: 'rules_scroll_view',
                  explicitChildNodes: true,
                  child: ListView.builder(
                    key: const ValueKey<String>('rules_scroll_view'),
                    controller: _controller,
                    padding: EdgeInsets.zero,
                    itemCount: chapters.length,
                    itemBuilder: (_, index) => chapters[index],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideTopBar extends StatelessWidget {
  const _GuideTopBar({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width < 600;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgPanelDark,
        border: Border(
          bottom: BorderSide(color: AppColors.borderHud, width: 2),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? AppSpacing.md : AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'guide.title'.tr(),
                  maxLines: 1,
                  style: AppTypography.gameButton(
                    fontSize: isPhone ? 18 : 20,
                    color: AppColors.textLight,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            PixelIconButton(
              semanticsId: 'rules_close_button',
              label: 'guide.close'.tr(),
              icon: Assets.icons.iconClose,
              compact: isPhone,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideEnd extends StatelessWidget {
  const _GuideEnd({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: PixelButton(
            semanticsId: 'rules_back_to_menu_button',
            label: 'common.actions.back_to_menu'.tr(),
            variant: PixelButtonVariant.primary,
            expand: true,
            onPressed: onClose,
          ),
        ),
      ),
    );
  }
}
