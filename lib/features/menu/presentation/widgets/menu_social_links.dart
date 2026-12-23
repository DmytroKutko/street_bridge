import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/pixel_icon_button.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// GitHub and YouTube buttons shown in the Web Main Menu footer.
class MenuSocialLinks extends StatelessWidget {
  const MenuSocialLinks({required this.compact, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PixelIconButton(
          semanticsId: 'menu_github_button',
          label: 'main_menu.open_github'.tr(),
          icon: Assets.icons.iconGithub,
          compact: compact,
          onPressed: () => context.read<MenuBloc>().add(
            const ProjectLinkRequested(ProjectLink.github),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        PixelIconButton(
          semanticsId: 'menu_youtube_button',
          label: 'main_menu.open_youtube'.tr(),
          icon: Assets.icons.iconYoutube,
          compact: compact,
          onPressed: () => context.read<MenuBloc>().add(
            const ProjectLinkRequested(ProjectLink.youtube),
          ),
        ),
      ],
    );
  }
}
