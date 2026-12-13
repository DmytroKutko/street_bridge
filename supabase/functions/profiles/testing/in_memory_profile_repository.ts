import {
  type BackendError,
  ok,
  type Result,
} from "../../_shared/errors/result.ts";
import type {
  AccountType,
  GuestMergeOutcome,
  GuestProfile,
  MatchHistoryEntry,
  PlayerSearchItem,
} from "../domain/entities/profile.ts";
import type {
  InsertGuestProfileInput,
  InsertGuestProfileOutcome,
  InsertRegisteredProfileInput,
  ProfileRepository,
  RegisteredProfileWriteOutcome,
} from "../domain/repositories/profile_repository.ts";

/** Seed shape for the fake; account fields default to an unmerged guest. */
export interface SeedProfile {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
  readonly createdAt: string;
  readonly inTable: boolean;
  readonly updatedAtMs: number;
  readonly accountType?: AccountType;
  readonly mergedIntoUserId?: string | null;
}

interface StoredProfile extends GuestProfile {
  readonly inTable: boolean;
  readonly updatedAtMs: number;
}

/** Mutable history row so the fake merge can rewrite participants like SQL does. */
export interface StoredHistoryRow extends MatchHistoryEntry {
  participantUserIds: string[];
}

const CREATED_AT = "2026-12-08T18:00:00.000Z";

/**
 * In-memory `ProfileRepository` for use case and `app.fetch` tests. Mirrors the
 * Postgres invariants that matter to the domain: unique `guest_code`,
 * case-insensitive unique `display_name`, and the merge RPC status rules.
 */
export class InMemoryProfileRepository implements ProfileRepository {
  readonly byUserId = new Map<string, StoredProfile>();
  readonly historyRows: StoredHistoryRow[] = [];
  insertAttempts = 0;
  /** Runs once before the next registered write to simulate a concurrent request. */
  beforeNextRegisteredWrite: (() => void) | null = null;

  seed(profile: SeedProfile): void {
    this.byUserId.set(profile.userId, {
      ...profile,
      accountType: profile.accountType ?? "guest",
      mergedIntoUserId: profile.mergedIntoUserId ?? null,
    });
  }

  seedHistory(
    row: Omit<StoredHistoryRow, "participantUserIds"> & {
      readonly participantUserIds: readonly string[];
    },
  ): void {
    this.historyRows.push({
      ...row,
      participantUserIds: [...row.participantUserIds],
    });
  }

  findByUserId(
    userId: string,
  ): Promise<Result<GuestProfile | null, BackendError>> {
    const found = this.byUserId.get(userId);
    return Promise.resolve(ok(found ? toEntity(found) : null));
  }

  insertGuestProfile(
    input: InsertGuestProfileInput,
  ): Promise<Result<InsertGuestProfileOutcome, BackendError>> {
    this.insertAttempts += 1;
    if (this.#codeTaken(input.guestCode)) {
      return Promise.resolve(ok({ duplicateCode: true }));
    }
    const created = this.#store(input, "guest");
    return Promise.resolve(
      ok({ duplicateCode: false, profile: toEntity(created) }),
    );
  }

  insertRegisteredProfile(
    input: InsertRegisteredProfileInput,
  ): Promise<Result<RegisteredProfileWriteOutcome, BackendError>> {
    this.insertAttempts += 1;
    this.#runConcurrentHook();
    if (this.byUserId.has(input.userId)) {
      return Promise.resolve(ok({ kind: "conflict" }));
    }
    if (this.#nameTaken(input.displayName, input.userId)) {
      return Promise.resolve(ok({ kind: "nickname_taken" }));
    }
    if (this.#codeTaken(input.guestCode)) {
      return Promise.resolve(ok({ kind: "duplicate_code" }));
    }
    const created = this.#store(input, "registered");
    return Promise.resolve(ok({ kind: "written", profile: toEntity(created) }));
  }

  promoteGuestToRegistered(
    userId: string,
    displayName: string,
  ): Promise<Result<RegisteredProfileWriteOutcome, BackendError>> {
    this.#runConcurrentHook();
    const row = this.byUserId.get(userId);
    if (!row || row.accountType !== "guest" || row.mergedIntoUserId !== null) {
      return Promise.resolve(ok({ kind: "conflict" }));
    }
    if (this.#nameTaken(displayName, userId)) {
      return Promise.resolve(ok({ kind: "nickname_taken" }));
    }
    const updated: StoredProfile = {
      ...row,
      accountType: "registered",
      displayName,
    };
    this.byUserId.set(userId, updated);
    return Promise.resolve(ok({ kind: "written", profile: toEntity(updated) }));
  }

  isDisplayNameTaken(
    displayName: string,
    exceptUserId: string,
  ): Promise<Result<boolean, BackendError>> {
    return Promise.resolve(ok(this.#nameTaken(displayName, exceptUserId)));
  }

  searchByDigits(
    callerUserId: string,
    digits: string,
    limit: number,
  ): Promise<Result<readonly PlayerSearchItem[], BackendError>> {
    const matches = [...this.byUserId.values()]
      .filter((profile) => profile.userId !== callerUserId)
      .filter((profile) => profile.mergedIntoUserId === null)
      .filter((profile) =>
        digits.length === 0 ? true : profile.guestCode.includes(digits)
      )
      .sort((a, b) => b.updatedAtMs - a.updatedAtMs)
      .slice(0, limit)
      .map((profile): PlayerSearchItem => ({
        userId: profile.userId,
        guestCode: profile.guestCode,
        displayName: profile.displayName,
        inTable: profile.inTable,
      }));
    return Promise.resolve(ok(matches));
  }

  listMatchHistory(
    callerUserId: string,
    limit: number,
  ): Promise<Result<readonly MatchHistoryEntry[], BackendError>> {
    const entries = this.historyRows
      .filter((row) => row.participantUserIds.includes(callerUserId))
      .sort((a, b) => Date.parse(b.finishedAt) - Date.parse(a.finishedAt))
      .slice(0, limit)
      .map((row): MatchHistoryEntry => ({
        id: row.id,
        tableId: row.tableId,
        matchId: row.matchId,
        summary: row.summary,
        finishedAt: row.finishedAt,
      }));
    return Promise.resolve(ok(entries));
  }

  countMatchHistory(
    callerUserId: string,
  ): Promise<Result<number, BackendError>> {
    return Promise.resolve(
      ok(
        this.historyRows.filter((row) =>
          row.participantUserIds.includes(callerUserId)
        ).length,
      ),
    );
  }

  /** Same decision order as the `merge_guest_into_account` SQL function. */
  mergeGuestIntoAccount(
    guestUserId: string,
    accountUserId: string,
  ): Promise<Result<GuestMergeOutcome, BackendError>> {
    const done = (status: GuestMergeOutcome["status"], movedMatches = 0) =>
      Promise.resolve(ok({ status, movedMatches }));

    const account = this.byUserId.get(accountUserId);
    if (!account || account.accountType !== "registered") {
      return done("account_not_registered");
    }
    const guest = this.byUserId.get(guestUserId);
    if (!guest) return done("nothing_to_merge");
    if (guest.accountType !== "guest") return done("guest_not_guest");
    if (guest.mergedIntoUserId === accountUserId) return done("already_merged");
    if (guest.mergedIntoUserId !== null) return done("merged_elsewhere");

    let moved = 0;
    for (const row of this.historyRows) {
      const ids = row.participantUserIds;
      if (ids.includes(guestUserId) && !ids.includes(accountUserId)) {
        row.participantUserIds = ids.map((id) =>
          id === guestUserId ? accountUserId : id
        );
        moved += 1;
      }
    }
    this.byUserId.set(guestUserId, {
      ...guest,
      mergedIntoUserId: accountUserId,
    });
    return done("merged", moved);
  }

  #store(
    input: { userId: string; guestCode: string; displayName: string },
    accountType: AccountType,
  ): StoredProfile {
    const created: StoredProfile = {
      ...input,
      accountType,
      mergedIntoUserId: null,
      createdAt: CREATED_AT,
      inTable: false,
      updatedAtMs: Date.now(),
    };
    this.byUserId.set(input.userId, created);
    return created;
  }

  #codeTaken(guestCode: string): boolean {
    return [...this.byUserId.values()].some((p) => p.guestCode === guestCode);
  }

  #nameTaken(displayName: string, exceptUserId: string): boolean {
    const lower = displayName.toLowerCase();
    return [...this.byUserId.values()].some((p) =>
      p.userId !== exceptUserId && p.displayName.toLowerCase() === lower
    );
  }

  #runConcurrentHook(): void {
    const hook = this.beforeNextRegisteredWrite;
    this.beforeNextRegisteredWrite = null;
    hook?.();
  }
}

function toEntity(profile: StoredProfile): GuestProfile {
  return {
    userId: profile.userId,
    guestCode: profile.guestCode,
    displayName: profile.displayName,
    accountType: profile.accountType,
    mergedIntoUserId: profile.mergedIntoUserId,
    createdAt: profile.createdAt,
  };
}
