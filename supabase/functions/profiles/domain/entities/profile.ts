/** Canonical anonymous guest profile provisioned per Firebase UID. */
export interface GuestProfile {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
  readonly createdAt: string;
}

/** Search result entry returned by live guest-code digit search. */
export interface PlayerSearchItem {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
  /** Authoritative DB flag: true if user currently has an active row in `table_players`. */
  readonly inTable: boolean;
}

/** Outcome of ensuring a caller's anonymous guest profile exists. */
export interface EnsureProfileResult {
  readonly profile: GuestProfile;
  readonly created: boolean;
}

/** Persisted completed (`±125`) match history record visible to its participants. */
export interface MatchHistoryEntry {
  readonly id: string;
  readonly tableId: string;
  readonly matchId: string | null;
  readonly summary: Readonly<Record<string, unknown>>;
  readonly finishedAt: string;
}
