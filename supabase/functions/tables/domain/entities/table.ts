import type {
  ActiveMatchSummary,
  MatchAbortReason,
  MultiplayerMatchStatus,
  MultiplayerPlayerView,
  SeatedPlayer,
  TableInvite,
  TableInviteStatus,
  TableLobby,
  TableStatus,
} from "../../../_shared/multiplayer/index.ts";

export type {
  ActiveMatchSummary,
  MatchAbortReason,
  MultiplayerMatchStatus,
  MultiplayerPlayerView,
  SeatedPlayer,
  TableInvite,
  TableInviteStatus,
  TableLobby,
  TableStatus,
};

/** Anonymous guest profile snapshot returned inside `CurrentSessionContext`. */
export interface TableGuestProfile {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
  readonly createdAt: string;
}

/** Caller session bootstrap payload returned by `GET /tables/current`. */
export interface CurrentSessionContext {
  readonly profile: TableGuestProfile;
  readonly activeTable: TableLobby | null;
  readonly activeMatch: ActiveMatchSummary | null;
  readonly pendingInvites: readonly TableInvite[];
}

/** Persisted `public.tables` header record. */
export interface TableRecord {
  readonly tableId: string;
  readonly hostUserId: string;
  readonly status: TableStatus;
  readonly maxPlayers: number;
  readonly createdAt: string;
  readonly updatedAt: string;
}

/** Active or historical match header used by lobby & launch workflows. */
export interface TableMatchRecord {
  readonly matchId: string;
  readonly tableId: string;
  readonly matchNumber: number;
  readonly status: MultiplayerMatchStatus;
  readonly stateVersion: number;
  readonly winnerSeatIndex: number | null;
  readonly disconnectedUserIds: readonly string[];
  readonly pausedAt: string | null;
  readonly pauseExpiresAt: string | null;
  readonly startedAt: string;
}

export type RespondInviteAction = "accept" | "decline";

export type RespondInviteResult =
  | { readonly status: "declined" }
  | { readonly status: "accepted"; readonly lobby: TableLobby };

export interface InvitePlayerResult {
  readonly invite: TableInvite;
  readonly lobby: TableLobby;
}

export interface StartMatchResult {
  readonly lobby: TableLobby;
  readonly playerView: MultiplayerPlayerView;
}

export type LeaveTableOutcome =
  | "left_lobby"
  | "aborted_to_lobby"
  | "table_closed";

export interface LeaveTableResult {
  readonly outcome: LeaveTableOutcome;
}

export interface CloseTableResult {
  readonly tableId: string;
  readonly status: "closed";
}

/** Strips host-only `pendingInvites` when returning a lobby view to a guest. */
export function sanitizeLobbyForViewer(
  lobby: TableLobby,
  viewerUserId: string,
): TableLobby {
  if (lobby.hostUserId === viewerUserId) {
    return lobby;
  }
  return {
    ...lobby,
    pendingInvites: [],
  };
}
