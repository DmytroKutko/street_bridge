import {
  assert,
  assertEquals,
  assertExists,
  assertNotEquals,
} from "@std/assert";
import {
  type BackendError,
  ok,
  type Result,
} from "../_shared/errors/result.ts";
import {
  botCodeFromUserId,
  botDisplayName,
  botUserId,
  buildMatchPauseState,
  isBotUserId,
  type PersistedMatchPrivateState,
  type PersistedMatchPublicState,
} from "../_shared/multiplayer/index.ts";
import type {
  RealtimeBroadcaster,
  RealtimeBroadcastMessage,
} from "../_shared/realtime/broadcaster.ts";
import type {
  MatchAbortReason,
  SeatedPlayer,
  TableGuestProfile,
  TableInvite,
  TableInviteStatus,
  TableLobby,
  TableMatchRecord,
  TableRecord,
  TableStatus,
} from "./domain/entities/table.ts";
import type {
  CreateMatchInput,
  TableRepository,
} from "./domain/repositories/table_repository.ts";
import { CancelInviteUseCase } from "./domain/usecases/cancel_invite_use_case.ts";
import { CreateTableUseCase } from "./domain/usecases/create_table_use_case.ts";
import { GetCurrentSessionUseCase } from "./domain/usecases/get_current_session_use_case.ts";
import { InvitePlayerUseCase } from "./domain/usecases/invite_player_use_case.ts";
import { AddBotUseCase } from "./domain/usecases/add_bot_use_case.ts";
import { KickPlayerUseCase } from "./domain/usecases/kick_player_use_case.ts";
import { LeaveOrCloseTableUseCase } from "./domain/usecases/leave_or_close_table_use_case.ts";
import { PlayAgainUseCase } from "./domain/usecases/play_again_use_case.ts";
import { RespondInviteUseCase } from "./domain/usecases/respond_invite_use_case.ts";
import { StartMatchUseCase } from "./domain/usecases/start_match_use_case.ts";
import { createTablesApp } from "./transport/app.ts";

interface StoredPlayer {
  tableId: string;
  userId: string;
  seatIndex: number;
  tableLosses: number;
  joinedAt: string;
  leftAt: string | null;
}

interface StoredInvite {
  inviteId: string;
  tableId: string;
  inviterUserId: string;
  inviteeUserId: string;
  status: TableInviteStatus;
  createdAt: string;
  respondedAt: string | null;
  expiresAt: string;
}

interface StoredMatch extends TableMatchRecord {
  abortedReason: MatchAbortReason | null;
  publicState: PersistedMatchPublicState;
  privateState: PersistedMatchPrivateState;
}

class SpyBroadcaster implements RealtimeBroadcaster {
  readonly messages: RealtimeBroadcastMessage[] = [];

  publishBatch(messages: readonly RealtimeBroadcastMessage[]): Promise<void> {
    this.messages.push(...messages);
    return Promise.resolve();
  }

  clear(): void {
    this.messages.length = 0;
  }
}

class FakeTableRepository implements TableRepository {
  readonly profiles = new Map<string, TableGuestProfile>();
  readonly tables = new Map<string, TableRecord>();
  readonly players: StoredPlayer[] = [];
  readonly invites = new Map<string, StoredInvite>();
  readonly matches = new Map<string, StoredMatch>();
  #idCounter = 1;
  nowIso = "2026-12-08T12:00:00.000Z";

  #nextUuid(): string {
    const suffix = String(this.#idCounter++).padStart(12, "0");
    return `00000000-0000-4000-8000-${suffix}`;
  }

  seedProfile(userId: string, guestCode: string): TableGuestProfile {
    const profile: TableGuestProfile = {
      userId,
      guestCode,
      displayName: `Guest_${guestCode}`,
      createdAt: this.nowIso,
    };
    this.profiles.set(userId, profile);
    return profile;
  }

  setPlayerTableLosses(tableId: string, userId: string, losses: number): void {
    const row = this.players.find(
      (p) => p.tableId === tableId && p.userId === userId && p.leftAt === null,
    );
    if (row) {
      row.tableLosses = losses;
    }
  }

  finishMatch(matchId: string, winnerSeatIndex: number): void {
    const match = this.matches.get(matchId);
    if (!match) return;
    this.matches.set(matchId, {
      ...match,
      status: "finished",
      winnerSeatIndex,
    });
    const table = this.tables.get(match.tableId);
    if (table) {
      this.tables.set(table.tableId, {
        ...table,
        status: "match_finished",
        updatedAt: this.nowIso,
      });
    }
  }

  pauseMatch(matchId: string, disconnectedUserIds: readonly string[]): void {
    const match = this.matches.get(matchId);
    if (!match) return;
    this.matches.set(matchId, {
      ...match,
      status: "paused",
      disconnectedUserIds: [...disconnectedUserIds],
      pausedAt: this.nowIso,
      pauseExpiresAt: "2026-12-08T12:02:00.000Z",
    });
  }

  #displayName(userId: string): string {
    const botCode = botCodeFromUserId(userId);
    if (botCode !== null) return botDisplayName(botCode);
    return this.profiles.get(userId)?.displayName ?? userId;
  }

  #toInvite(row: StoredInvite): TableInvite {
    return {
      inviteId: row.inviteId,
      tableId: row.tableId,
      inviterUserId: row.inviterUserId,
      inviterDisplayName: this.#displayName(row.inviterUserId),
      inviteeUserId: row.inviteeUserId,
      inviteeDisplayName: this.#displayName(row.inviteeUserId),
      status: row.status,
      createdAt: row.createdAt,
      expiresAt: row.expiresAt,
    };
  }

  #activeMatch(tableId: string): StoredMatch | null {
    const list = [...this.matches.values()]
      .filter(
        (m) =>
          m.tableId === tableId &&
          (m.status === "in_progress" || m.status === "paused"),
      )
      .sort((a, b) => b.matchNumber - a.matchNumber);
    return list[0] ?? null;
  }

  findProfileByUserId(
    userId: string,
  ): Promise<Result<TableGuestProfile | null, BackendError>> {
    return Promise.resolve(ok(this.profiles.get(userId) ?? null));
  }

  findActiveTableIdForUser(
    userId: string,
  ): Promise<Result<string | null, BackendError>> {
    const row = this.players.find(
      (p) => p.userId === userId && p.leftAt === null,
    );
    return Promise.resolve(ok(row?.tableId ?? null));
  }

  findTableById(
    tableId: string,
  ): Promise<Result<TableRecord | null, BackendError>> {
    return Promise.resolve(ok(this.tables.get(tableId) ?? null));
  }

  loadTableLobby(
    tableId: string,
    nowIso: string,
  ): Promise<Result<TableLobby | null, BackendError>> {
    const table = this.tables.get(tableId);
    if (!table) return Promise.resolve(ok(null));
    const activeMatch = this.#activeMatch(tableId);
    const disconnected = new Set(activeMatch?.disconnectedUserIds ?? []);
    const players: SeatedPlayer[] = this.players
      .filter((p) => p.tableId === tableId && p.leftAt === null)
      .sort((a, b) => a.seatIndex - b.seatIndex)
      .map((p) => ({
        seatIndex: p.seatIndex,
        userId: p.userId,
        displayName: this.#displayName(p.userId),
        isHost: p.userId === table.hostUserId,
        tableLosses: p.tableLosses,
        isConnected: !disconnected.has(p.userId),
        joinedAt: p.joinedAt,
        isBot: isBotUserId(p.userId),
      }));
    const nowMs = Date.parse(nowIso);
    const pendingInvites = [...this.invites.values()]
      .filter(
        (inv) =>
          inv.tableId === tableId &&
          inv.status === "pending" &&
          Date.parse(inv.expiresAt) > nowMs,
      )
      .map((inv) => this.#toInvite(inv));
    return Promise.resolve(
      ok({
        tableId: table.tableId,
        hostUserId: table.hostUserId,
        status: table.status,
        maxPlayers: table.maxPlayers,
        players,
        pendingInvites,
        activeMatchId: activeMatch?.matchId ?? null,
        updatedAt: table.updatedAt,
      }),
    );
  }

  createTableWithHost(
    hostUserId: string,
    maxPlayers: number,
  ): Promise<Result<TableRecord, BackendError>> {
    const tableId = this.#nextUuid();
    const record: TableRecord = {
      tableId,
      hostUserId,
      status: "waiting",
      maxPlayers,
      createdAt: this.nowIso,
      updatedAt: this.nowIso,
    };
    this.tables.set(tableId, record);
    this.players.push({
      tableId,
      userId: hostUserId,
      seatIndex: 0,
      tableLosses: 0,
      joinedAt: this.nowIso,
      leftAt: null,
    });
    return Promise.resolve(ok(record));
  }

  listActivePlayers(
    tableId: string,
  ): Promise<Result<readonly SeatedPlayer[], BackendError>> {
    const table = this.tables.get(tableId);
    if (!table) return Promise.resolve(ok([]));
    const activeMatch = this.#activeMatch(tableId);
    const disconnected = new Set(activeMatch?.disconnectedUserIds ?? []);
    const list = this.players
      .filter((p) => p.tableId === tableId && p.leftAt === null)
      .sort((a, b) => a.seatIndex - b.seatIndex)
      .map((p) => ({
        seatIndex: p.seatIndex,
        userId: p.userId,
        displayName: this.#displayName(p.userId),
        isHost: p.userId === table.hostUserId,
        tableLosses: p.tableLosses,
        isConnected: !disconnected.has(p.userId),
        joinedAt: p.joinedAt,
        isBot: isBotUserId(p.userId),
      }));
    return Promise.resolve(ok(list));
  }

  addPlayerToTable(params: {
    readonly tableId: string;
    readonly userId: string;
    readonly seatIndex: number;
  }): Promise<Result<SeatedPlayer, BackendError>> {
    const table = this.tables.get(params.tableId);
    const stored: StoredPlayer = {
      tableId: params.tableId,
      userId: params.userId,
      seatIndex: params.seatIndex,
      tableLosses: 0,
      joinedAt: this.nowIso,
      leftAt: null,
    };
    this.players.push(stored);
    return Promise.resolve(
      ok({
        seatIndex: stored.seatIndex,
        userId: stored.userId,
        displayName: this.#displayName(stored.userId),
        isHost: stored.userId === table?.hostUserId,
        tableLosses: 0,
        isConnected: true,
        joinedAt: stored.joinedAt,
        isBot: false,
      }),
    );
  }

  async addBotToTable(params: {
    readonly tableId: string;
    readonly botCode: string;
    readonly seatIndex: number;
  }): Promise<Result<SeatedPlayer, BackendError>> {
    const res = await this.addPlayerToTable({
      tableId: params.tableId,
      userId: botUserId(params.botCode),
      seatIndex: params.seatIndex,
    });
    return res.ok ? ok({ ...res.value, isBot: true }) : res;
  }

  markPlayerLeft(params: {
    readonly tableId: string;
    readonly userId: string;
    readonly leftAtIso: string;
  }): Promise<Result<void, BackendError>> {
    for (const p of this.players) {
      if (
        p.tableId === params.tableId &&
        p.userId === params.userId &&
        p.leftAt === null
      ) {
        p.leftAt = params.leftAtIso;
      }
    }
    return Promise.resolve(ok(undefined));
  }

  markAllActivePlayersLeft(
    tableId: string,
    leftAtIso: string,
  ): Promise<Result<void, BackendError>> {
    for (const p of this.players) {
      if (p.tableId === tableId && p.leftAt === null) {
        p.leftAt = leftAtIso;
      }
    }
    return Promise.resolve(ok(undefined));
  }

  updateTableStatus(
    tableId: string,
    status: TableStatus,
  ): Promise<Result<void, BackendError>> {
    const table = this.tables.get(tableId);
    if (table) {
      this.tables.set(tableId, { ...table, status, updatedAt: this.nowIso });
    }
    return Promise.resolve(ok(undefined));
  }

  expireStaleInvitesForTable(
    tableId: string,
    nowIso: string,
  ): Promise<Result<void, BackendError>> {
    const nowMs = Date.parse(nowIso);
    for (const inv of this.invites.values()) {
      if (
        inv.tableId === tableId &&
        inv.status === "pending" &&
        Date.parse(inv.expiresAt) <= nowMs
      ) {
        inv.status = "expired";
      }
    }
    return Promise.resolve(ok(undefined));
  }

  expireStaleInvitesForInvitee(
    inviteeUserId: string,
    nowIso: string,
  ): Promise<Result<void, BackendError>> {
    const nowMs = Date.parse(nowIso);
    for (const inv of this.invites.values()) {
      if (
        inv.inviteeUserId === inviteeUserId &&
        inv.status === "pending" &&
        Date.parse(inv.expiresAt) <= nowMs
      ) {
        inv.status = "expired";
      }
    }
    return Promise.resolve(ok(undefined));
  }

  listPendingInvitesForTable(
    tableId: string,
    nowIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>> {
    const nowMs = Date.parse(nowIso);
    const list = [...this.invites.values()]
      .filter(
        (inv) =>
          inv.tableId === tableId &&
          inv.status === "pending" &&
          Date.parse(inv.expiresAt) > nowMs,
      )
      .map((inv) => this.#toInvite(inv));
    return Promise.resolve(ok(list));
  }

  listPendingInvitesForInvitee(
    inviteeUserId: string,
    nowIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>> {
    const nowMs = Date.parse(nowIso);
    const list = [...this.invites.values()]
      .filter(
        (inv) =>
          inv.inviteeUserId === inviteeUserId &&
          inv.status === "pending" &&
          Date.parse(inv.expiresAt) > nowMs,
      )
      .map((inv) => this.#toInvite(inv));
    return Promise.resolve(ok(list));
  }

  findInviteById(
    inviteId: string,
  ): Promise<Result<TableInvite | null, BackendError>> {
    const inv = this.invites.get(inviteId);
    return Promise.resolve(ok(inv ? this.#toInvite(inv) : null));
  }

  createInvite(params: {
    readonly tableId: string;
    readonly inviterUserId: string;
    readonly inviteeUserId: string;
    readonly expiresAtIso: string;
  }): Promise<Result<TableInvite, BackendError>> {
    const inviteId = this.#nextUuid();
    const stored: StoredInvite = {
      inviteId,
      tableId: params.tableId,
      inviterUserId: params.inviterUserId,
      inviteeUserId: params.inviteeUserId,
      status: "pending",
      createdAt: this.nowIso,
      respondedAt: null,
      expiresAt: params.expiresAtIso,
    };
    this.invites.set(inviteId, stored);
    return Promise.resolve(ok(this.#toInvite(stored)));
  }

  updateInviteStatus(params: {
    readonly inviteId: string;
    readonly status: TableInviteStatus;
    readonly respondedAtIso: string | null;
  }): Promise<Result<void, BackendError>> {
    const inv = this.invites.get(params.inviteId);
    if (inv) {
      inv.status = params.status;
      inv.respondedAt = params.respondedAtIso;
    }
    return Promise.resolve(ok(undefined));
  }

  cancelPendingInvitesForTable(
    tableId: string,
    respondedAtIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>> {
    const cancelled: TableInvite[] = [];
    for (const inv of this.invites.values()) {
      if (inv.tableId === tableId && inv.status === "pending") {
        inv.status = "cancelled";
        inv.respondedAt = respondedAtIso;
        cancelled.push(this.#toInvite(inv));
      }
    }
    return Promise.resolve(ok(cancelled));
  }

  findActiveMatchForTable(
    tableId: string,
  ): Promise<Result<TableMatchRecord | null, BackendError>> {
    return Promise.resolve(ok(this.#activeMatch(tableId)));
  }

  findLatestFinishedMatchForTable(
    tableId: string,
  ): Promise<Result<TableMatchRecord | null, BackendError>> {
    const list = [...this.matches.values()]
      .filter((m) => m.tableId === tableId && m.status === "finished")
      .sort((a, b) => b.matchNumber - a.matchNumber);
    return Promise.resolve(ok(list[0] ?? null));
  }

  getMaxMatchNumberForTable(
    tableId: string,
  ): Promise<Result<number | null, BackendError>> {
    const nums = [...this.matches.values()]
      .filter((m) => m.tableId === tableId)
      .map((m) => m.matchNumber);
    return Promise.resolve(ok(nums.length > 0 ? Math.max(...nums) : null));
  }

  createMatchWithPrivateState(
    input: CreateMatchInput,
  ): Promise<Result<TableMatchRecord, BackendError>> {
    const matchId = this.#nextUuid();
    const stored: StoredMatch = {
      matchId,
      tableId: input.tableId,
      matchNumber: input.matchNumber,
      status: "in_progress",
      stateVersion: 1,
      winnerSeatIndex: null,
      disconnectedUserIds: [],
      pausedAt: null,
      pauseExpiresAt: null,
      startedAt: this.nowIso,
      abortedReason: null,
      publicState: input.publicState,
      privateState: input.privateState,
    };
    this.matches.set(matchId, stored);
    return Promise.resolve(ok(stored));
  }

  abortActiveMatchesForTable(params: {
    readonly tableId: string;
    readonly reason: MatchAbortReason;
    readonly abortedAtIso: string;
  }): Promise<Result<readonly TableMatchRecord[], BackendError>> {
    const aborted: TableMatchRecord[] = [];
    for (const [id, match] of this.matches.entries()) {
      if (
        match.tableId === params.tableId &&
        (match.status === "in_progress" || match.status === "paused")
      ) {
        const updated: StoredMatch = {
          ...match,
          status: "aborted",
          abortedReason: params.reason,
          pausedAt: null,
          pauseExpiresAt: null,
        };
        this.matches.set(id, updated);
        aborted.push(updated);
      }
    }
    return Promise.resolve(ok(aborted));
  }
}

function createFixture() {
  const repo = new FakeTableRepository();
  const broadcaster = new SpyBroadcaster();
  let currentNow = new Date("2026-12-08T12:00:00.000Z");
  const now = () => {
    repo.nowIso = currentNow.toISOString();
    return currentNow;
  };
  const setNow = (iso: string) => {
    currentNow = new Date(iso);
    repo.nowIso = iso;
  };
  let secretSeq = 1;
  const generateSecret = () => `secret-${secretSeq++}`;
  const generateSeed = () => 424242;

  repo.seedProfile("host_uid", "1001");
  repo.seedProfile("p2_uid", "2002");
  repo.seedProfile("p3_uid", "3003");
  repo.seedProfile("p4_uid", "4004");
  repo.seedProfile("p5_uid", "5005");

  return {
    repo,
    broadcaster,
    now,
    setNow,
    generateSecret,
    generateSeed,
    createTable: new CreateTableUseCase(repo, now),
    getCurrent: new GetCurrentSessionUseCase(repo, now),
    invitePlayer: new InvitePlayerUseCase(repo, broadcaster, now),
    cancelInvite: new CancelInviteUseCase(repo, broadcaster, now),
    respondInvite: new RespondInviteUseCase(repo, broadcaster, now),
    kickPlayer: new KickPlayerUseCase(repo, broadcaster, now),
    startMatch: new StartMatchUseCase({
      repository: repo,
      broadcaster,
      now,
      generateSeed,
      generateSecret,
    }),
    playAgain: new PlayAgainUseCase({
      repository: repo,
      broadcaster,
      now,
      generateSeed,
      generateSecret,
    }),
    leaveOrClose: new LeaveOrCloseTableUseCase(repo, broadcaster, now),
    addBot: new AddBotUseCase(repo, broadcaster, now, () => 0.1234),
  };
}

Deno.test("createTable enforces profile existence and single-active-table invariant", async () => {
  const fx = createFixture();

  const missingProfile = await fx.createTable.execute("unknown_uid");
  assertEquals(missingProfile.ok, false);
  if (!missingProfile.ok) {
    assertEquals(missingProfile.error.code, "NOT_FOUND");
  }

  const created = await fx.createTable.execute("host_uid");
  assert(created.ok);
  assertEquals(created.value.status, "waiting");
  assertEquals(created.value.maxPlayers, 4);
  assertEquals(created.value.players.length, 1);
  assertEquals(created.value.players[0]?.seatIndex, 0);
  assertEquals(created.value.players[0]?.isHost, true);

  const second = await fx.createTable.execute("host_uid");
  assertEquals(second.ok, false);
  if (!second.ok) {
    assertEquals(second.error.code, "ALREADY_IN_TABLE");
  }
});

Deno.test("invites enforce 1->2->3 capacity, self-invite, duplicate, already-in-table, expire (410), cancel, decline, and lowest free seat on accept", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  // Self-invite rejected with 400 VALIDATION_ERROR.
  const selfInv = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "host_uid",
  });
  assertEquals(selfInv.ok, false);
  if (!selfInv.ok) assertEquals(selfInv.error.code, "VALIDATION_ERROR");

  // Invite 3 players to fill all 4 slots (1 seated + 3 pending = 4).
  const inv2 = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p2_uid",
  });
  assert(inv2.ok);
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.topic === "user:p2_uid" && m.event === "invite_received",
    ),
    true,
  );

  // Duplicate pending invite fails 409 INVITE_ALREADY_PENDING.
  const dup = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p2_uid",
  });
  assertEquals(dup.ok, false);
  if (!dup.ok) assertEquals(dup.error.code, "INVITE_ALREADY_PENDING");

  const inv3 = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p3_uid",
  });
  assert(inv3.ok);
  const inv4 = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p4_uid",
  });
  assert(inv4.ok);

  // 4th invite (5th total slot) fails 409 TABLE_FULL.
  const inv5 = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p5_uid",
  });
  assertEquals(inv5.ok, false);
  if (!inv5.ok) assertEquals(inv5.error.code, "TABLE_FULL");

  // Cancel inv4 -> frees a slot & notifies user:p4_uid.
  fx.broadcaster.clear();
  const cancelRes = await fx.cancelInvite.execute({
    tableId,
    inviteId: inv4.value.invite.inviteId,
    callerUserId: "host_uid",
  });
  assert(cancelRes.ok);
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.topic === "user:p4_uid" && m.event === "invite_cancelled",
    ),
    true,
  );

  // Cancelling again -> 409 INVITE_NOT_PENDING.
  const cancelAgain = await fx.cancelInvite.execute({
    tableId,
    inviteId: inv4.value.invite.inviteId,
    callerUserId: "host_uid",
  });
  assertEquals(cancelAgain.ok, false);
  if (!cancelAgain.ok) {
    assertEquals(cancelAgain.error.code, "INVITE_NOT_PENDING");
  }

  // p3 declines -> broadcasts invite_declined + table_updated.
  fx.broadcaster.clear();
  const declineRes = await fx.respondInvite.execute({
    inviteId: inv3.value.invite.inviteId,
    callerUserId: "p3_uid",
    action: "decline",
  });
  assert(declineRes.ok);
  assertEquals(declineRes.value.status, "declined");
  assertEquals(
    fx.broadcaster.messages.some((m) => m.event === "invite_declined"),
    true,
  );

  // p2 accepts -> seated at seat 1, receives sanitized lobby (pendingInvites: []).
  fx.broadcaster.clear();
  const acceptRes = await fx.respondInvite.execute({
    inviteId: inv2.value.invite.inviteId,
    callerUserId: "p2_uid",
    action: "accept",
  });
  assert(acceptRes.ok);
  assertEquals(acceptRes.value.status, "accepted");
  if (acceptRes.value.status === "accepted") {
    assertEquals(acceptRes.value.lobby.players.length, 2);
    assertEquals(acceptRes.value.lobby.players[1]?.seatIndex, 1);
    assertEquals(acceptRes.value.lobby.pendingInvites.length, 0);
  }
  assertEquals(
    fx.broadcaster.messages.some((m) => m.event === "player_joined"),
    true,
  );

  // Inviting already-seated p2 fails 409 ALREADY_IN_TABLE.
  const alreadySeated = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p2_uid",
  });
  assertEquals(alreadySeated.ok, false);
  if (!alreadySeated.ok) {
    assertEquals(alreadySeated.error.code, "ALREADY_IN_TABLE");
  }

  // Invite p5, advance clock past 5 minutes -> respond returns 410 INVITE_EXPIRED.
  const invExpire = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p5_uid",
  });
  assert(invExpire.ok);

  // GET /current hides pending invites from guest p2, shows them to host & unseated p5.
  const hostCurrent = await fx.getCurrent.execute("host_uid");
  assert(hostCurrent.ok);
  assertEquals(hostCurrent.value.activeTable?.pendingInvites.length, 1);

  const guestCurrent = await fx.getCurrent.execute("p2_uid");
  assert(guestCurrent.ok);
  assertEquals(guestCurrent.value.activeTable?.pendingInvites.length, 0);
  assertEquals(guestCurrent.value.pendingInvites.length, 0);

  const inviteeCurrent = await fx.getCurrent.execute("p5_uid");
  assert(inviteeCurrent.ok);
  assertEquals(inviteeCurrent.value.activeTable, null);
  assertEquals(inviteeCurrent.value.pendingInvites.length, 1);

  fx.setNow("2026-12-08T12:05:01.000Z");
  const expiredResp = await fx.respondInvite.execute({
    inviteId: invExpire.value.invite.inviteId,
    callerUserId: "p5_uid",
    action: "accept",
  });
  assertEquals(expiredResp.ok, false);
  if (!expiredResp.ok) assertEquals(expiredResp.error.code, "INVITE_EXPIRED");
});

Deno.test("kick works in waiting and match_finished, blocks self-kick and playing", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  await fx.repo.addPlayerToTable({ tableId, userId: "p2_uid", seatIndex: 1 });
  await fx.repo.addPlayerToTable({ tableId, userId: "p3_uid", seatIndex: 2 });

  const selfKick = await fx.kickPlayer.execute({
    tableId,
    callerUserId: "host_uid",
    targetUserId: "host_uid",
  });
  assertEquals(selfKick.ok, false);
  if (!selfKick.ok) assertEquals(selfKick.error.code, "CANNOT_KICK_HOST");

  fx.broadcaster.clear();
  const kickedWaiting = await fx.kickPlayer.execute({
    tableId,
    callerUserId: "host_uid",
    targetUserId: "p2_uid",
  });
  assert(kickedWaiting.ok);
  assertEquals(kickedWaiting.value.players.map((p) => p.userId), [
    "host_uid",
    "p3_uid",
  ]);
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.topic === "user:p2_uid" && m.event === "player_kicked",
    ),
    true,
  );
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.topic === `table:${tableId}` && m.event === "player_kicked",
    ),
    true,
  );

  // Start match -> kicking during playing fails 409 TABLE_NOT_WAITING.
  const started = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(started.ok);

  const kickPlaying = await fx.kickPlayer.execute({
    tableId,
    callerUserId: "host_uid",
    targetUserId: "p3_uid",
  });
  assertEquals(kickPlaying.ok, false);
  if (!kickPlaying.ok) {
    assertEquals(kickPlaying.error.code, "TABLE_NOT_WAITING");
  }

  // Finish match -> kicking in match_finished succeeds!
  fx.repo.finishMatch(started.value.playerView.matchId, 0);
  const kickFinished = await fx.kickPlayer.execute({
    tableId,
    callerUserId: "host_uid",
    targetUserId: "p3_uid",
  });
  assert(kickFinished.ok);
  assertEquals(kickFinished.value.players.length, 1);
});

Deno.test("start match auto-cancels invites, rejects <2 players, and restart after abort increments match_number while preserving table_losses", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  // Rejects < 2 seated players.
  const tooFew = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assertEquals(tooFew.ok, false);
  if (!tooFew.ok) assertEquals(tooFew.error.code, "NOT_ENOUGH_PLAYERS");

  await fx.repo.addPlayerToTable({ tableId, userId: "p2_uid", seatIndex: 1 });
  await fx.repo.addPlayerToTable({ tableId, userId: "p3_uid", seatIndex: 2 });
  const pendingInv = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p4_uid",
  });
  assert(pendingInv.ok);

  fx.broadcaster.clear();
  const start1 = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(start1.ok);
  assertEquals(start1.value.lobby.status, "playing");
  assertEquals(start1.value.playerView.view.matchNumber, 1);
  assertEquals(start1.value.playerView.view.hand.length, 5);
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.topic === "user:p4_uid" && m.event === "invite_cancelled",
    ),
    true,
  );
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.topic === `table:${tableId}` && m.event === "match_started",
    ),
    true,
  );
  const handSyncs = fx.broadcaster.messages.filter(
    (m) => m.event === "player_state_synced",
  );
  assertEquals(handSyncs.length, 3);

  // Verify GET /current reports activeMatch with pauseState when paused.
  fx.repo.pauseMatch(start1.value.playerView.matchId, ["p3_uid"]);
  const currentPaused = await fx.getCurrent.execute("p3_uid");
  assert(currentPaused.ok);
  assertEquals(currentPaused.value.activeMatch?.canReconnect, true);
  assertEquals(currentPaused.value.activeMatch?.status, "paused");
  assertEquals(
    currentPaused.value.activeMatch?.pauseState?.disconnectedUserIds,
    ["p3_uid"],
  );
  // Check helper sanity
  assertExists(
    buildMatchPauseState({
      disconnectedUserIds: ["p3_uid"],
      pausedAt: fx.repo.nowIso,
      pauseExpiresAt: "2026-12-08T12:02:00.000Z",
      displayNameByUserId: { p3_uid: "Guest_3003" },
    }),
  );

  // Simulate accumulated table_losses before p3 leaves mid-match.
  fx.repo.setPlayerTableLosses(tableId, "host_uid", 2);
  fx.repo.setPlayerTableLosses(tableId, "p2_uid", 1);

  // Guest p3 leaves during playing -> returns host + p2 to waiting lobby!
  fx.broadcaster.clear();
  const guestLeave = await fx.leaveOrClose.leave({
    tableId,
    callerUserId: "p3_uid",
  });
  assert(guestLeave.ok);
  assertEquals(guestLeave.value.outcome, "aborted_to_lobby");
  assertEquals(
    fx.broadcaster.messages.some(
      (m) =>
        m.event === "match_aborted" &&
        Array.isArray(m.payload.removed_user_ids) &&
        m.payload.removed_user_ids[0] === "p3_uid",
    ),
    true,
  );

  // Restart via startMatch -> match_number MUST be 2 and tableLosses preserved!
  const start2 = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(start2.ok);
  assertEquals(start2.value.playerView.view.matchNumber, 2);
  assertEquals(start2.value.playerView.view.tableLosses, { 0: 2, 1: 1 });
  assertEquals(start2.value.playerView.view.players.length, 2);
});

Deno.test("play-again preserves table_losses, excludes kicked/left players, rotates secrets, and picks valid lead seat", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  await fx.repo.addPlayerToTable({ tableId, userId: "p2_uid", seatIndex: 1 });
  await fx.repo.addPlayerToTable({ tableId, userId: "p3_uid", seatIndex: 2 });

  const start1 = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(start1.ok);
  const firstMatchId = start1.value.playerView.matchId;
  const firstHostTopic = start1.value.playerView.handChannelTopic;

  // Finish match 1 with seat 2 (p3) winning, and seat 0/1 having losses.
  fx.repo.setPlayerTableLosses(tableId, "host_uid", 1);
  fx.repo.setPlayerTableLosses(tableId, "p2_uid", 3);
  fx.repo.setPlayerTableLosses(tableId, "p3_uid", 0);
  fx.repo.finishMatch(firstMatchId, 2);

  // Host kicks p3 (the previous winner!) before Play Again.
  const kickRes = await fx.kickPlayer.execute({
    tableId,
    callerUserId: "host_uid",
    targetUserId: "p3_uid",
  });
  assert(kickRes.ok);

  const rematch = await fx.playAgain.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(rematch.ok);
  assertEquals(rematch.value.playerView.view.matchNumber, 2);
  assertEquals(
    rematch.value.playerView.view.players.map((p) => p.userId),
    ["host_uid", "p2_uid"],
  );
  assertEquals(rematch.value.playerView.view.tableLosses, { 0: 1, 1: 3 });
  // Previous winner seat 2 was kicked, so lead seat falls back to seat 0.
  assertEquals(rematch.value.playerView.view.activeSeatIndex, 0);
  assertNotEquals(rematch.value.playerView.handChannelTopic, firstHostTopic);
});

Deno.test("host leave and close teardown active matches, cancel invites, clear all seats, and broadcast table_closed", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  await fx.repo.addPlayerToTable({ tableId, userId: "p2_uid", seatIndex: 1 });
  await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p3_uid",
  });

  // Guest leave while waiting returns left_lobby.
  const guestLeave = await fx.leaveOrClose.leave({
    tableId,
    callerUserId: "p2_uid",
  });
  assert(guestLeave.ok);
  assertEquals(guestLeave.value.outcome, "left_lobby");

  // Re-seat p2, start match, then host leaves -> table_closed!
  await fx.repo.addPlayerToTable({ tableId, userId: "p2_uid", seatIndex: 1 });
  const started = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(started.ok);

  fx.broadcaster.clear();
  const hostLeave = await fx.leaveOrClose.leave({
    tableId,
    callerUserId: "host_uid",
  });
  assert(hostLeave.ok);
  assertEquals(hostLeave.value.outcome, "table_closed");
  assertEquals(fx.repo.tables.get(tableId)?.status, "closed");
  assertEquals(
    fx.repo.players.filter((p) => p.tableId === tableId && p.leftAt === null)
      .length,
    0,
  );
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.event === "table_closed" && m.payload.reason === "host_left",
    ),
    true,
  );

  // Create a second table and test explicit close endpoint.
  const t2Res = await fx.createTable.execute("host_uid");
  assert(t2Res.ok);
  const t2Id = t2Res.value.tableId;
  await fx.invitePlayer.execute({
    tableId: t2Id,
    callerUserId: "host_uid",
    inviteeUserId: "p3_uid",
  });

  fx.broadcaster.clear();
  const closeRes = await fx.leaveOrClose.close({
    tableId: t2Id,
    callerUserId: "host_uid",
  });
  assert(closeRes.ok);
  assertEquals(closeRes.value, { tableId: t2Id, status: "closed" });
  assertEquals(
    fx.broadcaster.messages.some((m) => m.event === "invite_cancelled"),
    true,
  );
  assertEquals(
    fx.broadcaster.messages.some(
      (m) => m.event === "table_closed" && m.payload.reason === "host_closed",
    ),
    true,
  );
});

Deno.test("Hono app.fetch transport handles CORS OPTIONS, 401 auth, 400 Zod validation, and 201/200 wire envelopes", async () => {
  const fx = createFixture();
  const app = createTablesApp({
    repository: fx.repo,
    broadcaster: fx.broadcaster,
    now: fx.now,
    generateSeed: fx.generateSeed,
    generateSecret: fx.generateSecret,
    authOptions: {
      verifyToken: (token) => {
        if (token.startsWith("valid:")) {
          return Promise.resolve({
            ok: true,
            user: {
              uid: token.slice(6),
              isAnonymous: true,
              signInProvider: "anonymous",
              role: "authenticated",
            },
          });
        }
        return Promise.resolve({ ok: false, reason: "Invalid token." });
      },
    },
  });

  // OPTIONS preflight
  const optRes = await app.fetch(
    new Request("http://localhost/", { method: "OPTIONS" }),
  );
  assertEquals(optRes.status, 200);
  assertEquals(optRes.headers.get("Access-Control-Allow-Origin"), "*");

  // Missing auth -> 401
  const unauthRes = await app.fetch(
    new Request("http://localhost/current", { method: "GET" }),
  );
  assertEquals(unauthRes.status, 401);
  const unauthJson = await unauthRes.json();
  assertEquals(unauthJson.ok, false);
  assertEquals(unauthJson.error.code, "UNAUTHORIZED");

  // Invalid UUID path param -> 400 VALIDATION_ERROR
  const badUuidRes = await app.fetch(
    new Request("http://localhost/not-a-uuid/start", {
      method: "POST",
      headers: { Authorization: "Bearer valid:host_uid" },
    }),
  );
  assertEquals(badUuidRes.status, 400);
  const badUuidJson = await badUuidRes.json();
  assertEquals(badUuidJson.error.code, "VALIDATION_ERROR");

  // POST / -> 201 { ok: true, data: { lobby }, server_time }
  const createRes = await app.fetch(
    new Request("http://localhost/", {
      method: "POST",
      headers: {
        Authorization: "Bearer valid:host_uid",
        "Content-Type": "application/json",
      },
      body: "{}",
    }),
  );
  assertEquals(createRes.status, 201);
  const createJson = await createRes.json();
  assertEquals(createJson.ok, true);
  assertExists(createJson.server_time);
  const tableId: string = createJson.data.lobby.table_id;

  // Invalid invite payload -> 400 VALIDATION_ERROR
  const badBodyRes = await app.fetch(
    new Request(`http://localhost/${tableId}/invites`, {
      method: "POST",
      headers: {
        Authorization: "Bearer valid:host_uid",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ invitee_user_id: "" }),
    }),
  );
  assertEquals(badBodyRes.status, 400);

  // Invite -> Accept -> Start -> Close over HTTP
  const inviteRes = await app.fetch(
    new Request(`http://localhost/${tableId}/invites`, {
      method: "POST",
      headers: {
        Authorization: "Bearer valid:host_uid",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ invitee_user_id: "p2_uid" }),
    }),
  );
  assertEquals(inviteRes.status, 201);
  const inviteJson = await inviteRes.json();
  const inviteId: string = inviteJson.data.invite.invite_id;

  const acceptRes = await app.fetch(
    new Request(`http://localhost/invites/${inviteId}/respond`, {
      method: "POST",
      headers: {
        Authorization: "Bearer valid:p2_uid",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ action: "accept" }),
    }),
  );
  assertEquals(acceptRes.status, 200);
  const acceptJson = await acceptRes.json();
  assertEquals(acceptJson.data.status, "accepted");
  assertEquals(acceptJson.data.lobby.players.length, 2);

  const startRes = await app.fetch(
    new Request(`http://localhost/${tableId}/start`, {
      method: "POST",
      headers: { Authorization: "Bearer valid:host_uid" },
    }),
  );
  assertEquals(startRes.status, 201);
  const startJson = await startRes.json();
  assertEquals(startJson.data.lobby.status, "playing");
  assertEquals(startJson.data.player_view.state_version, 1);

  const closeRes = await app.fetch(
    new Request(`http://localhost/${tableId}/close`, {
      method: "POST",
      headers: { Authorization: "Bearer valid:host_uid" },
    }),
  );
  assertEquals(closeRes.status, 200);
  const closeJson = await closeRes.json();
  assertEquals(closeJson.data, { table_id: tableId, status: "closed" });
});

Deno.test("add bot: host-only, lowest free seat, unique Bot_XXXX codes, capacity counts pending invites", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  const notHost = await fx.addBot.execute({ tableId, callerUserId: "p2_uid" });
  assert(!notHost.ok);
  assertEquals(notHost.error.code, "FORBIDDEN");

  const first = await fx.addBot.execute({ tableId, callerUserId: "host_uid" });
  assert(first.ok);
  const bot1 = first.value.players[1];
  assertEquals(bot1?.userId, "bot:1234");
  assertEquals(bot1?.displayName, "Bot_1234");
  assertEquals(bot1?.isBot, true);
  assertEquals(bot1?.isConnected, true);
  assertEquals(first.value.players[0]?.isBot, false);
  assertEquals(fx.broadcaster.messages.at(-1)?.event, "table_updated");

  // Same random draw again: the code must still be unique per table.
  const second = await fx.addBot.execute({ tableId, callerUserId: "host_uid" });
  assert(second.ok);
  const bot2 = second.value.players[2];
  assertEquals(bot2?.isBot, true);
  assert(bot2?.userId !== bot1?.userId);

  // Seat 3 is reserved by a pending invite: no room for a third bot.
  const invite = await fx.invitePlayer.execute({
    tableId,
    callerUserId: "host_uid",
    inviteeUserId: "p2_uid",
  });
  assert(invite.ok);
  const full = await fx.addBot.execute({ tableId, callerUserId: "host_uid" });
  assert(!full.ok);
  assertEquals(full.error.code, "TABLE_FULL");
});

Deno.test("remove bot via kick: no personal channel, seat freed", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;
  const added = await fx.addBot.execute({ tableId, callerUserId: "host_uid" });
  assert(added.ok);
  fx.broadcaster.clear();

  const removed = await fx.kickPlayer.execute({
    tableId,
    callerUserId: "host_uid",
    targetUserId: "bot:1234",
  });
  assert(removed.ok);
  assertEquals(removed.value.players.length, 1);
  assert(!fx.broadcaster.messages.some((m) => m.topic.startsWith("user:")));
  assertEquals(
    fx.broadcaster.messages.map((m) => m.event),
    ["player_kicked", "table_updated"],
  );
});

Deno.test("solo host + bots starts a match; bots get no hand channel; Play Again keeps bots", async () => {
  const fx = createFixture();
  const tableRes = await fx.createTable.execute("host_uid");
  assert(tableRes.ok);
  const tableId = tableRes.value.tableId;

  const lonely = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(!lonely.ok);
  assertEquals(lonely.error.code, "NOT_ENOUGH_PLAYERS");

  for (let i = 0; i < 3; i++) {
    const res = await fx.addBot.execute({ tableId, callerUserId: "host_uid" });
    assert(res.ok);
  }
  fx.broadcaster.clear();
  const started = await fx.startMatch.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(started.ok);
  const view = started.value.playerView.view;
  assertEquals(view.players.map((p) => p.isBot), [false, true, true, true]);
  const stored = [...fx.repo.matches.values()].at(-1);
  assertExists(stored);
  assertEquals(
    stored.privateState.session.seats.map((seat) => seat.isBot === true),
    [false, true, true, true],
  );
  assertEquals(Object.keys(stored.privateState.playerChannelSecrets), [
    "host_uid",
  ]);
  assertEquals(
    fx.broadcaster.messages.filter((m) => m.event === "player_state_synced")
      .length,
    1,
  );

  fx.repo.finishMatch(stored.matchId, 0);
  const again = await fx.playAgain.execute({
    tableId,
    callerUserId: "host_uid",
  });
  assert(again.ok);
  assertEquals(
    again.value.playerView.view.players.filter((p) => p.isBot).length,
    3,
  );
});
