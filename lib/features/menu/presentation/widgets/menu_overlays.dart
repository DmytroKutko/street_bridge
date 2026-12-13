import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';
import 'package:street_bridge/features/menu/presentation/widgets/incoming_invite_modal.dart';
import 'package:street_bridge/features/menu/presentation/widgets/web_exit_notice_modal.dart';
import 'package:street_bridge/features/settings/presentation/widgets/options_modal.dart';

/// Modal overlays layered above the Main Menu HUD: Options modal, live
/// incoming invite modal, and Web signed-out notice.
class MenuOverlays extends StatelessWidget {
  const MenuOverlays({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        BlocSelector<MenuBloc, MenuState, ({bool isOpen, String appVersion})>(
          selector: (state) =>
              (isOpen: state.isOptionsOpen, appVersion: state.appVersion),
          builder: (context, slice) {
            if (!slice.isOpen) {
              return const SizedBox.shrink();
            }
            return OptionsModal(
              appVersion: slice.appVersion,
              onClose: () => context.read<MenuBloc>().add(
                const OptionsModalToggled(isOpen: false),
              ),
            );
          },
        ),
        BlocSelector<MenuBloc, MenuState, ({TableInvite? invite, bool isBusy})>(
          selector: (state) => (
            invite: state.incomingInvite,
            isBusy: state.status == MenuStatus.busy,
          ),
          builder: (context, slice) {
            final invite = slice.invite;
            if (invite == null) {
              return const SizedBox.shrink();
            }
            return IncomingInviteModal(
              invite: invite,
              isSubmitting: slice.isBusy,
              onAccept: () => context.read<MenuBloc>().add(
                RespondInviteRequested(
                  inviteId: invite.inviteId,
                  action: InviteResponseAction.accept,
                ),
              ),
              onDecline: () => context.read<MenuBloc>().add(
                RespondInviteRequested(
                  inviteId: invite.inviteId,
                  action: InviteResponseAction.decline,
                ),
              ),
              onExpired: () => context.read<MenuBloc>().add(
                IncomingInviteExpired(invite.inviteId),
              ),
            );
          },
        ),
        BlocSelector<MenuBloc, MenuState, bool>(
          selector: (state) => kIsWeb && state.status == MenuStatus.exited,
          builder: (context, showWebNotice) {
            if (!showWebNotice) {
              return const SizedBox.shrink();
            }
            return const WebExitNoticeModal();
          },
        ),
      ],
    );
  }
}
