import type {
  Card,
  MatchEndReason,
  Rank,
  SanitizedPlayerView,
  SanitizedSeatSummary,
  Suit,
  TableSessionState,
  TurnEvent,
} from "../game_rules/types.ts";

export const SHORT_NETWORK_GRACE_SECONDS = 15;
export const PAUSE_AUTO_TIMEOUT_SECONDS = 120;
export const INVITE_TTL_SECONDS = 300;
/** AFK window on the round results screen before silent seats auto-continue. */
export const ROUND_CONTINUE_TIMEOUT_SECONDS = 60;

export type TableStatus = "waiting" | "playing" | "match_finished" | "closed";

export type TableInviteStatus =
  | "pending"
  | "accepted"
  | "declined"
  | "cancelled"
  | "expired";

export type MultiplayerMatchStatus =
  | "in_progress"
  | "paused"
  | "finished"
  | "aborted";

export type MatchAbortReason =
  | "player_left"
  | "host_disconnected"
  | "guest_disconnected"
  | "disconnect_timeout"
  | "host_closed";

export interface SeatedPlayer {
  readonly seatIndex: number;
  readonly userId: string;
  readonly displayName: string;
  readonly isHost: boolean;
  readonly tableLosses: number;
  readonly isConnected: boolean;
  readonly joinedAt: string;
  /** Server bot seat (`userId` = `bot:XXXX`, `displayName` = `Bot_XXXX`). */
  readonly isBot: boolean;
}

export interface TableInvite {
  readonly inviteId: string;
  readonly tableId: string;
  readonly inviterUserId: string;
  readonly inviterDisplayName: string;
  readonly inviteeUserId: string;
  readonly inviteeDisplayName: string;
  readonly status: TableInviteStatus;
  readonly createdAt: string;
  readonly expiresAt: string;
}

export interface TableLobby {
  readonly tableId: string;
  readonly hostUserId: string;
  readonly status: TableStatus;
  readonly maxPlayers: number;
  readonly players: readonly SeatedPlayer[];
  readonly pendingInvites: readonly TableInvite[];
  readonly activeMatchId: string | null;
  readonly updatedAt: string;
}

export interface MatchPauseState {
  readonly disconnectedUserIds: readonly string[];
  readonly disconnectedDisplayNames: readonly string[];
  readonly pausedAt: string;
  readonly pauseExpiresAt: string;
  readonly graceWindowSeconds: number;
  readonly timeoutSeconds: number;
}

export interface ActiveMatchSummary {
  readonly matchId: string;
  readonly tableId: string;
  readonly matchNumber: number;
  readonly status: MultiplayerMatchStatus;
  readonly stateVersion: number;
  readonly pauseState: MatchPauseState | null;
  readonly canReconnect: boolean;
}

export interface MultiplayerPlayerView {
  readonly matchId: string;
  readonly tableId: string;
  readonly stateVersion: number;
  readonly matchStatus: MultiplayerMatchStatus;
  readonly pauseState: MatchPauseState | null;
  readonly handChannelTopic: string;
  readonly view: SanitizedPlayerView;
}

export interface MoveReceipt {
  readonly matchId: string;
  readonly moveId: string;
  readonly idempotentReplay: boolean;
  readonly stateVersion: number;
  readonly events: readonly TurnEvent[];
  readonly playerView: MultiplayerPlayerView;
}

export interface PersistedMatchPublicState {
  readonly tableId: string;
  readonly hostUserId: string;
  readonly matchNumber: number;
  readonly roundNumber: number;
  readonly drawDeckCount: number;
  readonly topDiscardCard: Card | null;
  readonly activeSuit: Suit;
  readonly topRank: Rank;
  readonly consecutiveSameRankCount: number;
  readonly activeSeatIndex: number;
  readonly hasDrawnThisTurn: boolean;
  readonly uncoveredSixPending: boolean;
  readonly matchScores: Readonly<Record<number, number>>;
  readonly tableLosses: Readonly<Record<number, number>>;
  readonly winnerSeatIndex: number | null;
  readonly loserSeatIndices: readonly number[];
  readonly players: readonly SanitizedSeatSummary[];
}

export interface PersistedMatchPrivateState {
  readonly session: TableSessionState;
  readonly playerChannelSecrets: Readonly<Record<string, string>>;
  readonly rngSeed: number;
}

export interface MatchHistoryPlayerSummary {
  readonly seatIndex: number;
  readonly userId: string;
  readonly displayName: string;
  readonly finalMatchScore: number;
  readonly tableLossesAfter: number;
  readonly isWinner: boolean;
  readonly isLoser: boolean;
  readonly isBot: boolean;
}

export interface MatchHistorySummaryPayload {
  readonly matchNumber: number;
  readonly endReason: MatchEndReason;
  readonly winnerSeatIndex: number | null;
  readonly loserSeatIndices: readonly number[];
  /** Feeds the generated `match_history.with_bots` column (casual-only marker). */
  readonly withBots: boolean;
  readonly players: readonly MatchHistoryPlayerSummary[];
}
