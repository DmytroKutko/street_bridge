import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_state.dart';

/// Pure state reduction result for incoming `user:<uid>` Realtime events.
typedef MenuRealtimeReduction = ({MenuState state, bool playInvitePing});

/// Applies an authoritative [CurrentSessionContext] snapshot onto [state].
MenuState reduceSessionLoaded(
  MenuState state, {
  required CurrentSessionContext session,
  required String fallbackDisplayName,
  required String appVersion,
}) {
  final displayName = session.profileDisplayName.isNotEmpty
      ? session.profileDisplayName
      : fallbackDisplayName;
  return state.copyWith(
    status: MenuStatus.ready,
    displayName: displayName,
    appVersion: appVersion,
    activeTable: session.activeTable,
    activeMatch: session.activeMatch,
    incomingInvite: session.activeTable == null
        ? findFirstUnexpiredInvite(session.pendingInvites)
        : null,
    failure: null,
  );
}

/// Maps a successful `RespondInvite` response onto the next [MenuState].
MenuState reduceRespondInviteSuccess(
  MenuState state, {
  required InviteResponseAction action,
  required RespondInviteResult response,
}) {
  final lobby = response.lobby;
  if (action == InviteResponseAction.accept && lobby != null) {
    return state.copyWith(
      status: MenuStatus.ready,
      incomingInvite: null,
      activeTable: lobby,
      navigateToTableId: lobby.tableId,
    );
  }
  return state.copyWith(status: MenuStatus.ready, incomingInvite: null);
}

/// Maps a failed `RespondInvite` response onto the next [MenuState], dismissing
/// expired or cancelled invitations with a localized toast key.
MenuState reduceRespondInviteFailure(MenuState state, Failure failure) {
  if (failure is ServerFailure &&
      (failure.code == 'INVITE_EXPIRED' ||
          failure.code == 'INVITE_NOT_PENDING')) {
    return state.copyWith(
      status: MenuStatus.ready,
      incomingInvite: null,
      toastMessage: failure.code == 'INVITE_EXPIRED'
          ? 'invite.expired'
          : 'invite.cancelled',
    );
  }
  return state.copyWith(status: MenuStatus.ready, failure: failure);
}

/// Maps a failed `ResumePausedMatch` response onto [MenuState], clearing stale
/// match banners when the backend reports `MATCH_NOT_PAUSED` or `NOT_FOUND`.
MenuState reduceResumeMatchFailure(MenuState state, Failure failure) {
  final isStale =
      failure is ServerFailure &&
      (failure.code == 'MATCH_NOT_PAUSED' || failure.code == 'NOT_FOUND');
  return state.copyWith(
    status: MenuStatus.ready,
    activeMatch: isStale ? null : state.activeMatch,
    failure: failure,
  );
}

/// Applies a live [MenuRealtimeEvent] onto [state] without side effects.
MenuRealtimeReduction reduceMenuRealtimeEvent(
  MenuState state,
  MenuRealtimeEvent event,
) {
  switch (event) {
    case InviteReceivedMenuEvent(:final invite):
      if (state.activeTable != null) {
        return (state: state, playInvitePing: false);
      }
      return (
        state: state.copyWith(incomingInvite: invite, failure: null),
        playInvitePing: true,
      );
    case InviteCancelledMenuEvent(:final inviteId):
      if (state.incomingInvite?.inviteId != inviteId) {
        return (state: state, playInvitePing: false);
      }
      return (
        state: state.copyWith(
          incomingInvite: null,
          toastMessage: 'invite.cancelled',
        ),
        playInvitePing: false,
      );
    case PlayerKickedMenuEvent(:final tableId):
      final isSameTable =
          state.activeTable?.tableId == tableId ||
          state.activeMatch?.tableId == tableId;
      return (
        state: state.copyWith(
          activeTable: isSameTable ? null : state.activeTable,
          activeMatch: isSameTable ? null : state.activeMatch,
          toastMessage: 'invite.kicked_toast',
        ),
        playInvitePing: false,
      );
  }
}

/// Returns the first pending invite that has not passed its `expiresAt` UTC deadline.
TableInvite? findFirstUnexpiredInvite(
  List<TableInvite> invites, {
  DateTime? nowUtc,
}) {
  final reference = nowUtc ?? DateTime.now().toUtc();
  for (final invite in invites) {
    if (invite.status == TableInviteStatus.pending &&
        invite.expiresAt.isAfter(reference)) {
      return invite;
    }
  }
  return null;
}
