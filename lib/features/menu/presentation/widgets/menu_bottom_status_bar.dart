import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_social_links.dart';

/// Bottom Main Menu status footer showing live connection state on the left
/// and the app version with build number (`v1.0.1 (15)`) on the right.
///
/// On Web it also hosts [MenuSocialLinks]: centered in the same row, or in a
/// row of their own on phones, where the texts leave no space between them.
class MenuBottomStatusBar extends StatelessWidget {
  const MenuBottomStatusBar({
    required this.formFactor,
    this.showSocialLinks = kIsWeb,
    super.key,
  });

  final ScreenFormFactor formFactor;

  /// Web only; overridable so tests can cover both variants.
  final bool showSocialLinks;

  @override
  Widget build(BuildContext context) {
    final isPhone = formFactor.isPhone;
    final horizontalPad = isPhone ? AppSpacing.md : AppSpacing.lg;
    final fontSize = isPhone ? 13.0 : 15.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        AppSpacing.xs,
        horizontalPad,
        isPhone ? AppSpacing.sm : AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSocialLinks && isPhone) ...[
            const MenuSocialLinks(compact: true),
            const SizedBox(height: AppSpacing.xs),
          ],
          Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  BlocSelector<MenuBloc, MenuState, MenuConnectionStatus>(
                    selector: (state) => state.connectionStatus,
                    builder: (context, status) => _ConnectionStatusBadge(
                      status: status,
                      fontSize: fontSize,
                    ),
                  ),
                  const Spacer(),
                  _AppVersionLabel(fontSize: fontSize),
                ],
              ),
              if (showSocialLinks && !isPhone)
                const MenuSocialLinks(compact: false),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppVersionLabel extends StatelessWidget {
  const _AppVersionLabel({required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MenuBloc, MenuState, String>(
      selector: (state) => state.appVersion,
      builder: (context, appVersion) {
        return Semantics(
          identifier: 'menu_app_version',
          label: appVersion,
          excludeSemantics: true,
          child: Text(
            appVersion,
            key: const ValueKey<String>('menu_app_version'),
            style: AppTypography.gameStatus(fontSize: fontSize),
          ),
        );
      },
    );
  }
}

class _ConnectionStatusBadge extends StatelessWidget {
  const _ConnectionStatusBadge({required this.status, required this.fontSize});

  final MenuConnectionStatus status;
  final double fontSize;

  StatusDotKind get _dotKind => switch (status) {
    MenuConnectionStatus.online => StatusDotKind.online,
    MenuConnectionStatus.reconnecting => StatusDotKind.warning,
    MenuConnectionStatus.offline => StatusDotKind.offline,
  };

  String get _label => switch (status) {
    MenuConnectionStatus.online => 'common.status.online'.tr(),
    MenuConnectionStatus.reconnecting => 'common.status.reconnecting'.tr(),
    MenuConnectionStatus.offline => 'common.status.offline'.tr(),
  };

  @override
  Widget build(BuildContext context) {
    final label = _label;
    return Semantics(
      identifier: 'menu_online_status',
      label: label,
      excludeSemantics: true,
      child: Row(
        key: const ValueKey<String>('menu_online_status'),
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerStatusDot(kind: _dotKind),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: AppTypography.gameStatus(fontSize: fontSize)),
        ],
      ),
    );
  }
}
