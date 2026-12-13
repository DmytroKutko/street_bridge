import { assert, assertEquals, assertExists } from "@std/assert";
import {
  type BackendError,
  ok,
  type Result,
} from "../_shared/errors/result.ts";
import {
  type Card,
  type MatchState,
  type TableSessionState,
} from "../_shared/game_rules/index.ts";
import {
  buildHandChannelTopic,
  type MatchAbortReason,
  type MatchHistorySummaryPayload,
  type PersistedMatchPrivateState,
  serializeMatchHistorySummary,
  type TableLobby,
  type TableStatus,
} from "../_shared/multiplayer/index.ts";
import type {
  RealtimeBroadcaster,
  RealtimeBroadcastMessage,
} from "../_shared/realtime/broadcaster.ts";
import type {
  ActiveSeatedPlayer,
  MatchAggregate,
  MatchRecord,
  RecordedMove,
} from "./domain/entities/match.ts";
import type {
  AbortMatchAndCloseTableInput,
  AbortMatchToLobbyInput,
  CommitMoveInput,
  CommitMoveOutcome,
  GameRepository,
  PlayerConnectionChange,
  SetPlayerConnectionInput,
} from "./domain/repositories/game_repository.ts";
import { AbortMatchUseCaseImpl } from "./domain/usecases/abort_match_use_case.ts";
import { ContinueRoundUseCaseImpl } from "./domain/usecases/continue_round_use_case.ts";
import { GetMatchStateUseCaseImpl } from "./domain/usecases/get_match_state_use_case.ts";
import { PauseMatchUseCaseImpl } from "./domain/usecases/pause_match_use_case.ts";
import { PlayBotMoveUseCaseImpl } from "./domain/usecases/play_bot_move_use_case.ts";
import { ResumeMatchUseCaseImpl } from "./domain/usecases/resume_match_use_case.ts";
import { SubmitMoveUseCaseImpl } from "./domain/usecases/submit_move_use_case.ts";
import { createGameApp } from "./transport/app.ts";

const TABLE_ID = "11111111-1111-4111-8111-111111111111";
const MATCH_ID = "22222222-2222-4222-8222-222222222222";
const MOVE_ID_1 = "33333333-3333-4333-8333-333333333331";
const MOVE_ID_2 = "33333333-3333-4333-8333-333333333332";
const MOVE_ID_3 = "33333333-3333-4333-8333-333333333333";

const HOST_UID = "firebase_host_0001";
const GUEST1_UID = "firebase_guest_0002";
const GUEST2_UID = "firebase_guest_0003";
const OUTSIDER_UID = "firebase_outsider_9999";
const BOT_UID = "bot:4321";

const HOST_SECRET = "sec-host-aaa";
const GUEST1_SECRET = "sec-guest1-bbb";
const GUEST2_SECRET = "sec-guest2-ccc";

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

interface FakeHistoryEntry {
  readonly tableId: string;
  readonly matchId: string;
  readonly participantUserIds: readonly string[];
  readonly summary: MatchHistorySummaryPayload;
}

class FakeGameRepository implements GameRepository {
  match: MatchRecord | null;
  privateState: PersistedMatchPrivateState;
  seatedPlayers: ActiveSeatedPlayer[];
  tableStatus: TableStatus = "playing";
  readonly moves = new Map<string, RecordedMove>();
  readonly matchHistory: FakeHistoryEntry[] = [];
  forceCommitOutcome: CommitMoveOutcome | null = null;
  readonly connectionCalls: SetPlayerConnectionInput[] = [];
  onBeforeCommit?: () => void;
  /** Simulates another request committing first under the SQL row lock. */
  onBeforeConnectionChange?: () => void;

  constructor(initial: {
    match: MatchRecord;
    privateState: PersistedMatchPrivateState;
    seatedPlayers: ActiveSeatedPlayer[];
  }) {
    this.match = initial.match;
    this.privateState = initial.privateState;
    this.seatedPlayers = initial.seatedPlayers;
  }

  loadMatchContext(
    matchId: string,
  ): Promise<Result<MatchAggregate | null, BackendError>> {
    if (!this.match || this.match.matchId !== matchId) {
      return Promise.resolve(ok(null));
    }
    return Promise.resolve(
      ok({
        match: { ...this.match },
        privateState: this.privateState,
        seatedPlayers: [...this.seatedPlayers],
      }),
    );
  }

  findMoveById(
    matchId: string,
    moveId: string,
  ): Promise<Result<RecordedMove | null, BackendError>> {
    const move = this.moves.get(moveId);
    if (!move || move.matchId !== matchId) {
      return Promise.resolve(ok(null));
    }
    return Promise.resolve(ok(move));
  }

  commitMove(
    input: CommitMoveInput,
  ): Promise<Result<CommitMoveOutcome, BackendError>> {
    this.onBeforeCommit?.();
    if (this.forceCommitOutcome) {
      const forced = this.forceCommitOutcome;
      this.forceCommitOutcome = null;
      return Promise.resolve(ok(forced));
    }
    if (this.moves.has(input.moveId)) {
      return Promise.resolve(ok({ kind: "duplicate_move" }));
    }
    if (!this.match || this.match.matchId !== input.matchId) {
      return Promise.resolve(
        ok({ kind: "conflict", currentVersion: null, currentStatus: null }),
      );
    }
    if (
      this.match.status !== "in_progress" ||
      this.match.stateVersion !== input.expectedVersion
    ) {
      return Promise.resolve(
        ok({
          kind: "conflict",
          currentVersion: this.match.stateVersion,
          currentStatus: this.match.status,
        }),
      );
    }

    const nextVersion = input.expectedVersion + 1;
    this.match = {
      ...this.match,
      stateVersion: nextVersion,
      status: input.nextMatchStatus,
      lastMoveId: input.moveId,
      winnerSeatIndex: input.winnerSeatIndex ?? null,
      finishedAt: input.nextMatchStatus === "finished"
        ? "2026-12-08T19:00:00.000Z"
        : this.match.finishedAt,
    };
    this.privateState = input.nextPrivateState;
    this.moves.set(input.moveId, {
      moveId: input.moveId,
      matchId: input.matchId,
      stateVersion: nextVersion,
      actorUserId: input.actorUserId,
      actorSeatIndex: input.actorSeatIndex,
      commandType: input.commandType,
      resultEvents: input.resultEvents,
    });

    if (input.nextMatchStatus === "finished") {
      this.tableStatus = "match_finished";
      if (input.updatedTableLosses) {
        this.seatedPlayers = this.seatedPlayers.map((player) => ({
          ...player,
          tableLosses: input.updatedTableLosses?.[String(player.seatIndex)] ??
            player.tableLosses,
        }));
      }
      if (input.historyParticipantIds && input.historySummary) {
        this.matchHistory.push({
          tableId: input.tableId,
          matchId: input.matchId,
          participantUserIds: input.historyParticipantIds,
          summary: input.historySummary,
        });
      }
    }

    return Promise.resolve(
      ok({ kind: "committed", stateVersion: nextVersion }),
    );
  }

  setPlayerConnection(
    input: SetPlayerConnectionInput,
  ): Promise<Result<PlayerConnectionChange | null, BackendError>> {
    // Mirrors the `set_match_player_connection` SQL RPC semantics.
    this.connectionCalls.push(input);
    this.onBeforeConnectionChange?.();
    this.onBeforeConnectionChange = undefined;
    if (
      !this.match ||
      this.match.matchId !== input.matchId ||
      (this.match.status !== "in_progress" && this.match.status !== "paused")
    ) {
      return Promise.resolve(ok(null));
    }
    const previousStatus = this.match.status;
    const wasDisconnected = this.match.disconnectedUserIds.includes(
      input.userId,
    );
    if (input.connected) {
      const next = this.match.disconnectedUserIds.filter(
        (uid) => uid !== input.userId,
      );
      const resumes = previousStatus === "paused" && next.length === 0;
      this.match = {
        ...this.match,
        disconnectedUserIds: next,
        status: resumes ? "in_progress" : previousStatus,
        pausedAt: resumes ? null : this.match.pausedAt,
        pauseExpiresAt: resumes ? null : this.match.pauseExpiresAt,
      };
    } else {
      const keepDeadline = previousStatus === "paused" &&
        this.match.pausedAt !== null && this.match.pauseExpiresAt !== null;
      this.match = {
        ...this.match,
        status: "paused",
        disconnectedUserIds: wasDisconnected
          ? this.match.disconnectedUserIds
          : [...this.match.disconnectedUserIds, input.userId],
        pausedAt: keepDeadline ? this.match.pausedAt : input.nowIso,
        pauseExpiresAt: keepDeadline ? this.match.pauseExpiresAt : new Date(
          Date.parse(input.nowIso) + input.pauseTimeoutSeconds * 1000,
        ).toISOString(),
      };
    }
    return Promise.resolve(
      ok({ previousStatus, wasDisconnected, match: { ...this.match } }),
    );
  }

  abortMatchAndCloseTable(
    input: AbortMatchAndCloseTableInput,
  ): Promise<Result<boolean, BackendError>> {
    if (
      !this.match ||
      this.match.matchId !== input.matchId ||
      this.match.status !== "paused"
    ) {
      return Promise.resolve(ok(false));
    }
    this.match = {
      ...this.match,
      status: "aborted",
      abortedReason: input.abortedReason,
      finishedAt: input.nowIso,
      pausedAt: null,
      pauseExpiresAt: null,
    };
    this.tableStatus = "closed";
    this.seatedPlayers = [];
    return Promise.resolve(ok(true));
  }

  abortMatchToLobby(
    input: AbortMatchToLobbyInput,
  ): Promise<Result<TableLobby | null, BackendError>> {
    if (
      !this.match ||
      this.match.matchId !== input.matchId ||
      this.match.status !== "paused"
    ) {
      return Promise.resolve(ok(null));
    }
    this.match = {
      ...this.match,
      status: "aborted",
      abortedReason: input.abortedReason,
      finishedAt: input.nowIso,
      pausedAt: null,
      pauseExpiresAt: null,
    };
    const removedSet = new Set(input.removedUserIds);
    this.seatedPlayers = this.seatedPlayers.filter(
      (player) => !removedSet.has(player.userId),
    );
    this.tableStatus = "waiting";

    const lobby: TableLobby = {
      tableId: input.tableId,
      hostUserId: this.match.hostUserId,
      status: "waiting",
      maxPlayers: 4,
      players: this.seatedPlayers.map((player) => ({
        seatIndex: player.seatIndex,
        userId: player.userId,
        displayName: player.displayName,
        isHost: player.isHost,
        tableLosses: player.tableLosses,
        isConnected: true,
        joinedAt: player.joinedAt,
        isBot: false,
      })),
      pendingInvites: [],
      activeMatchId: null,
      updatedAt: input.nowIso,
    };
    return Promise.resolve(ok(lobby));
  }
}

function createFixture(options?: {
  threePlayers?: boolean;
  matchScores?: Readonly<Record<number, number>>;
  hands?: Readonly<Record<number, readonly Card[]>>;
  topDiscard?: Card;
  drawDeck?: readonly Card[];
  status?: "in_progress" | "paused" | "finished" | "aborted";
  disconnectedUserIds?: readonly string[];
  pausedAt?: string | null;
  pauseExpiresAt?: string | null;
  /** Seat 1 is a server bot (`bot:4321`) instead of GUEST1. */
  botAtSeat1?: boolean;
  activeSeatIndex?: number;
}): {
  repo: FakeGameRepository;
  broadcaster: SpyBroadcaster;
} {
  const three = options?.threePlayers ?? false;
  const botAtSeat1 = options?.botAtSeat1 ?? false;
  const allSeatedPlayers: ActiveSeatedPlayer[] = [
    {
      seatIndex: 0,
      userId: HOST_UID,
      displayName: "Guest_0001",
      isHost: true,
      tableLosses: 0,
      joinedAt: "2026-12-08T18:00:00.000Z",
    },
    {
      seatIndex: 1,
      userId: GUEST1_UID,
      displayName: "Guest_0002",
      isHost: false,
      tableLosses: 0,
      joinedAt: "2026-12-08T18:00:05.000Z",
    },
    ...(three
      ? [
        {
          seatIndex: 2,
          userId: GUEST2_UID,
          displayName: "Guest_0003",
          isHost: false,
          tableLosses: 0,
          joinedAt: "2026-12-08T18:00:10.000Z",
        },
      ]
      : []),
  ];
  const seatedPlayers = botAtSeat1
    ? allSeatedPlayers.filter((p) => p.seatIndex !== 1)
    : allSeatedPlayers;

  const topDiscard: Card = options?.topDiscard ??
    { suit: "hearts", rank: "9" };
  const defaultHands: Record<number, readonly Card[]> = {
    0: [
      { suit: "hearts", rank: "10" },
      { suit: "spades", rank: "K" },
    ],
    1: [
      { suit: "clubs", rank: "Q" },
      { suit: "diamonds", rank: "A" },
    ],
  };
  if (three) {
    defaultHands[2] = [
      { suit: "spades", rank: "9" },
      { suit: "clubs", rank: "10" },
    ];
  }

  const matchScores: Record<number, number> = options?.matchScores
    ? { ...options.matchScores }
    : three
    ? { 0: 0, 1: 0, 2: 0 }
    : { 0: 0, 1: 0 };

  const matchState: MatchState = {
    matchNumber: 1,
    status: "in_progress",
    matchScores,
    winnerSeatIndex: null,
    loserSeatIndices: [],
    round: {
      roundNumber: 1,
      drawDeck: options?.drawDeck ?? [
        { suit: "spades", rank: "Q" },
        { suit: "diamonds", rank: "10" },
        { suit: "clubs", rank: "K" },
      ],
      discardPile: [topDiscard],
      activeSuit: topDiscard.suit,
      topRank: topDiscard.rank,
      consecutiveSameRankCount: 1,
      hands: options?.hands ?? defaultHands,
      activeSeatIndex: options?.activeSeatIndex ?? 0,
      hasDrawnThisTurn: false,
      uncoveredSixPending: false,
      lastActorSeatIndex: null,
    },
  };

  const session: TableSessionState = {
    tableId: TABLE_ID,
    hostUserId: HOST_UID,
    status: "playing",
    seats: allSeatedPlayers.map((p) =>
      botAtSeat1 && p.seatIndex === 1
        ? {
          seatIndex: 1,
          userId: BOT_UID,
          displayName: "Bot_4321",
          isBot: true,
        }
        : {
          seatIndex: p.seatIndex,
          userId: p.userId,
          displayName: p.displayName,
        }
    ),
    tableLosses: three ? { 0: 0, 1: 0, 2: 0 } : { 0: 0, 1: 0 },
    match: matchState,
  };

  const privateState: PersistedMatchPrivateState = {
    session,
    playerChannelSecrets: {
      [HOST_UID]: HOST_SECRET,
      ...(botAtSeat1 ? {} : { [GUEST1_UID]: GUEST1_SECRET }),
      ...(three ? { [GUEST2_UID]: GUEST2_SECRET } : {}),
    },
    rngSeed: 123456,
  };

  const matchRecord: MatchRecord = {
    matchId: MATCH_ID,
    tableId: TABLE_ID,
    hostUserId: HOST_UID,
    matchNumber: 1,
    status: options?.status ?? "in_progress",
    stateVersion: 1,
    disconnectedUserIds: options?.disconnectedUserIds ?? [],
    pausedAt: options?.pausedAt ?? null,
    pauseExpiresAt: options?.pauseExpiresAt ?? null,
    abortedReason: null,
    winnerSeatIndex: null,
    lastMoveId: null,
    startedAt: "2026-12-08T18:01:00.000Z",
    finishedAt: null,
  };

  return {
    repo: new FakeGameRepository({
      match: matchRecord,
      privateState,
      seatedPlayers,
    }),
    broadcaster: new SpyBroadcaster(),
  };
}

Deno.test("GET state enforces anti-cheat isolation, 403 for outsiders, and 404 for unknown match", async () => {
  const { repo } = createFixture();
  const useCase = new GetMatchStateUseCaseImpl(repo);

  const hostRes = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
  });
  assert(hostRes.ok);
  assertEquals(
    hostRes.value.playerView.handChannelTopic,
    buildHandChannelTopic(MATCH_ID, HOST_SECRET),
  );
  assertEquals(hostRes.value.playerView.view.viewerSeatIndex, 0);
  assertEquals(hostRes.value.playerView.view.hand, [
    { suit: "hearts", rank: "10" },
    { suit: "spades", rank: "K" },
  ]);
  assertEquals(hostRes.value.playerView.view.players[1]?.cardCount, 2);

  const guestRes = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
  });
  assert(guestRes.ok);
  assertEquals(
    guestRes.value.playerView.handChannelTopic,
    buildHandChannelTopic(MATCH_ID, GUEST1_SECRET),
  );
  assertEquals(guestRes.value.playerView.view.viewerSeatIndex, 1);
  assertEquals(guestRes.value.playerView.view.hand, [
    { suit: "clubs", rank: "Q" },
    { suit: "diamonds", rank: "A" },
  ]);

  const forbidden = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: OUTSIDER_UID,
  });
  assert(!forbidden.ok);
  assertEquals(forbidden.error.code, "FORBIDDEN");

  const notFound = await useCase.execute({
    matchId: "99999999-9999-4999-8999-999999999999",
    callerUserId: HOST_UID,
  });
  assert(!notFound.ok);
  assertEquals(notFound.error.code, "NOT_FOUND");
});

Deno.test("play-turn happy path commits version 2 and broadcasts turn_resolved + per-player private hands", async () => {
  const { repo, broadcaster } = createFixture();
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  const res = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: {
      type: "play_turn",
      cards: [{ suit: "hearts", rank: "10" }],
    },
  });

  assert(res.ok);
  assertEquals(res.value.idempotentReplay, false);
  assertEquals(res.value.stateVersion, 2);
  assertEquals(res.value.playerView.view.hand, [{ suit: "spades", rank: "K" }]);
  assertEquals(res.value.playerView.view.activeSeatIndex, 1);
  assertEquals(res.value.events[0]?.type, "cards_played");

  // 1 public turn_resolved + 2 scoped player_state_synced messages.
  assertEquals(broadcaster.messages.length, 3);
  const publicMsg = broadcaster.messages[0];
  assertEquals(publicMsg?.topic, `table:${TABLE_ID}`);
  assertEquals(publicMsg?.event, "turn_resolved");
  assertEquals(publicMsg?.payload.state_version, 2);
  assertEquals(publicMsg?.payload.move_id, MOVE_ID_1);
  assertEquals(publicMsg?.payload.actor_seat_index, 0);

  const hostSync = broadcaster.messages.find(
    (m) => m.topic === buildHandChannelTopic(MATCH_ID, HOST_SECRET),
  );
  const guestSync = broadcaster.messages.find(
    (m) => m.topic === buildHandChannelTopic(MATCH_ID, GUEST1_SECRET),
  );
  assertExists(hostSync);
  assertExists(guestSync);
  const hostView = hostSync.payload.player_view as Record<string, unknown>;
  const guestView = guestSync.payload.player_view as Record<string, unknown>;
  assertEquals(
    (hostView.view as Record<string, unknown>).hand,
    [{ suit: "spades", rank: "K" }],
  );
  assertEquals(
    (guestView.view as Record<string, unknown>).hand,
    [
      { suit: "clubs", rank: "Q" },
      { suit: "diamonds", rank: "A" },
    ],
  );
});

Deno.test("draw-card and pass-turn happy paths advance version and pass turn to next seat", async () => {
  const { repo, broadcaster } = createFixture();
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  const drawRes = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "draw_card" },
  });
  assert(drawRes.ok);
  assertEquals(drawRes.value.stateVersion, 2);
  assertEquals(drawRes.value.playerView.view.hand.length, 3);
  assertEquals(drawRes.value.playerView.view.hasDrawnThisTurn, true);
  assertEquals(drawRes.value.playerView.view.activeSeatIndex, 0);

  broadcaster.clear();

  const passRes = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_2,
    expectedVersion: 2,
    command: { type: "pass_turn" },
  });
  assert(passRes.ok);
  assertEquals(passRes.value.stateVersion, 3);
  assertEquals(passRes.value.playerView.view.activeSeatIndex, 1);
  assertEquals(passRes.value.events, [
    { type: "turn_passed", seatIndex: 0, nextSeatIndex: 1 },
  ]);
  assertEquals(broadcaster.messages.length, 3);
});

Deno.test("move_id idempotent replay returns 200 with idempotentReplay=true and exact stored events", async () => {
  const { repo, broadcaster } = createFixture();
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  const first = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: {
      type: "play_turn",
      cards: [{ suit: "hearts", rank: "10" }],
    },
  });
  assert(first.ok);
  broadcaster.clear();

  // Retry exact same move_id with stale expectedVersion=1 -> must replay, NOT conflict!
  const replay = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: {
      type: "play_turn",
      cards: [{ suit: "hearts", rank: "10" }],
    },
  });
  assert(replay.ok);
  assertEquals(replay.value.idempotentReplay, true);
  assertEquals(replay.value.stateVersion, 2);
  assertEquals(replay.value.events, first.value.events);
  assertEquals(broadcaster.messages.length, 0);
  assertEquals(repo.match?.stateVersion, 2);
});

Deno.test("expected_version conflict returns 409 VERSION_CONFLICT with current_player_view", async () => {
  const { repo, broadcaster } = createFixture();
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  // Advance to version 2 first.
  const first = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "draw_card" },
  });
  assert(first.ok);

  // Submit a new move_id with stale expectedVersion=1.
  const conflict = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_2,
    expectedVersion: 1,
    command: { type: "pass_turn" },
  });
  assert(!conflict.ok);
  assertEquals(conflict.error.code, "VERSION_CONFLICT");
  assertExists(conflict.error.currentPlayerView);
  const view = conflict.error.currentPlayerView as Record<string, unknown>;
  assertEquals(view.state_version, 2);
});

Deno.test("commit conflict race (e.g. concurrent pause) reloads latest state and returns 409 MATCH_PAUSED", async () => {
  const { repo, broadcaster } = createFixture();
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  // Simulate another request pausing the match right before DB commit.
  repo.onBeforeCommit = () => {
    if (repo.match) {
      repo.match = {
        ...repo.match,
        status: "paused",
        disconnectedUserIds: [GUEST1_UID],
        pausedAt: "2026-12-08T18:05:00.000Z",
        pauseExpiresAt: "2026-12-08T18:07:00.000Z",
      };
    }
  };

  const res = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "draw_card" },
  });
  assert(!res.ok);
  assertEquals(res.error.code, "MATCH_PAUSED");
  const view = res.error.currentPlayerView as Record<string, unknown>;
  assertEquals(view.match_status, "paused");
  assertExists(view.pause_state);
});

Deno.test("moving while paused returns 409 MATCH_PAUSED and illegal move returns 422 RULE_*", async () => {
  const pausedFixture = createFixture({
    status: "paused",
    disconnectedUserIds: [GUEST1_UID],
    pausedAt: "2026-12-08T18:10:00.000Z",
    pauseExpiresAt: "2026-12-08T18:12:00.000Z",
  });
  const pausedUseCase = new SubmitMoveUseCaseImpl(
    pausedFixture.repo,
    pausedFixture.broadcaster,
  );
  const pausedRes = await pausedUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "draw_card" },
  });
  assert(!pausedRes.ok);
  assertEquals(pausedRes.error.code, "MATCH_PAUSED");
  assertExists(pausedRes.error.currentPlayerView);

  const activeFixture = createFixture();
  const activeUseCase = new SubmitMoveUseCaseImpl(
    activeFixture.repo,
    activeFixture.broadcaster,
  );

  // Non-active player attempts move -> RULE_NOT_ACTIVE_PLAYER (422).
  const wrongTurn = await activeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
    moveId: MOVE_ID_2,
    expectedVersion: 1,
    command: { type: "draw_card" },
  });
  assert(!wrongTurn.ok);
  assertEquals(wrongTurn.error.code, "RULE_NOT_ACTIVE_PLAYER");

  // Active player plays non-matching suit/rank -> RULE_ILLEGAL_SEQUENCE (422).
  const illegalCard = await activeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_3,
    expectedVersion: 1,
    command: {
      type: "play_turn",
      cards: [{ suit: "spades", rank: "K" }],
    },
  });
  assert(!illegalCard.ok);
  assertEquals(illegalCard.error.code, "RULE_ILLEGAL_SEQUENCE");
});

Deno.test("match finish (±125) writes match_history, updates table_losses, sets match_finished, broadcasts match_ended", async () => {
  // Seat 0 empties last card (10♥); Seat 1 holds A♦ (15) + K♣ (10) = +25 -> 110 + 25 = 135 > 125!
  const { repo, broadcaster } = createFixture({
    matchScores: { 0: 0, 1: 110 },
    hands: {
      0: [{ suit: "hearts", rank: "10" }],
      1: [
        { suit: "diamonds", rank: "A" },
        { suit: "clubs", rank: "K" },
      ],
    },
  });
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  const res = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: {
      type: "play_turn",
      cards: [{ suit: "hearts", rank: "10" }],
    },
  });

  assert(res.ok);
  assertEquals(repo.match?.status, "finished");
  assertEquals(repo.tableStatus, "match_finished");
  assertEquals(repo.seatedPlayers[0]?.tableLosses, 0);
  assertEquals(repo.seatedPlayers[1]?.tableLosses, 1);

  assertEquals(repo.matchHistory.length, 1);
  const history = repo.matchHistory[0];
  assertExists(history);
  assertEquals(history.participantUserIds, [HOST_UID, GUEST1_UID]);
  assertEquals(history.summary.endReason, "score_over_limit");
  assertEquals(history.summary.loserSeatIndices, [1]);
  assertEquals(history.summary.players[1]?.finalMatchScore, 135);
  assertEquals(history.summary.players[1]?.tableLossesAfter, 1);
  assertEquals(history.summary.players[1]?.isLoser, true);

  const matchEndedMsg = broadcaster.messages.find(
    (m) => m.event === "match_ended",
  );
  assertExists(matchEndedMsg);
  assertEquals(matchEndedMsg.topic, `table:${TABLE_ID}`);
  assertEquals(matchEndedMsg.payload.reason, "score_over_limit");
  assertEquals(matchEndedMsg.payload.loser_seat_indices, [1]);
  assertEquals(matchEndedMsg.payload.updated_table_losses, { 0: 0, 1: 1 });
});

Deno.test("pause & resume lifecycle: idempotent pause, partial resume, full resume", async () => {
  let currentNow = new Date("2026-12-08T18:10:00.000Z");
  const { repo, broadcaster } = createFixture({ threePlayers: true });
  const pauseUseCase = new PauseMatchUseCaseImpl(
    repo,
    broadcaster,
    () => currentNow,
  );
  const resumeUseCase = new ResumeMatchUseCaseImpl(repo, broadcaster);

  // Reject unknown disconnected_user_id (400).
  const badTarget = await pauseUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    disconnectedUserId: OUTSIDER_UID,
  });
  assert(!badTarget.ok);
  assertEquals(badTarget.error.code, "VALIDATION_ERROR");

  // First pause for GUEST1.
  const pause1 = await pauseUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    disconnectedUserId: GUEST1_UID,
  });
  assert(pause1.ok);
  assertEquals(pause1.value.status, "paused");
  assertEquals(pause1.value.pauseState.disconnectedUserIds, [GUEST1_UID]);
  assertEquals(pause1.value.pauseState.pausedAt, "2026-12-08T18:10:00.000Z");
  assertEquals(
    pause1.value.pauseState.pauseExpiresAt,
    "2026-12-08T18:12:00.000Z",
  );
  assertEquals(broadcaster.messages[0]?.event, "match_paused");

  // Advance 10s and pause GUEST2 too -> preserves original deadline, dedupes cleanly.
  currentNow = new Date("2026-12-08T18:10:10.000Z");
  const pause2 = await pauseUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    disconnectedUserId: GUEST2_UID,
  });
  assert(pause2.ok);
  assertEquals(pause2.value.pauseState.disconnectedUserIds, [
    GUEST1_UID,
    GUEST2_UID,
  ]);
  assertEquals(
    pause2.value.pauseState.pauseExpiresAt,
    "2026-12-08T18:12:00.000Z",
  );

  broadcaster.clear();

  // GUEST1 reconnects while GUEST2 is still disconnected -> resumed=false, updated match_paused broadcast.
  const partialResume = await resumeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
  });
  assert(partialResume.ok);
  assertEquals(partialResume.value.resumed, false);
  assertEquals(partialResume.value.playerView.matchStatus, "paused");
  assertEquals(
    partialResume.value.playerView.pauseState?.disconnectedUserIds,
    [GUEST2_UID],
  );
  assertEquals(broadcaster.messages.length, 1);
  assertEquals(broadcaster.messages[0]?.event, "match_paused");
  broadcaster.clear();

  // GUEST2 reconnects -> resumed=true, match back to in_progress, match_resumed broadcast!
  const fullResume = await resumeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST2_UID,
  });
  assert(fullResume.ok);
  assertEquals(fullResume.value.resumed, true);
  assertEquals(fullResume.value.playerView.matchStatus, "in_progress");
  assertEquals(fullResume.value.playerView.pauseState, null);
  assertEquals(
    fullResume.value.playerView.handChannelTopic,
    buildHandChannelTopic(MATCH_ID, GUEST2_SECRET),
  );
  assertEquals(broadcaster.messages.length, 1);
  assertEquals(broadcaster.messages[0]?.event, "match_resumed");
  assertEquals(broadcaster.messages[0]?.payload.resumed_user_id, GUEST2_UID);
});

Deno.test("resume is race-safe: a concurrent pause of another player is never lost", async () => {
  const now = new Date("2026-12-08T18:10:00.000Z");
  const { repo, broadcaster } = createFixture({ threePlayers: true });
  const pauseUseCase = new PauseMatchUseCaseImpl(repo, broadcaster, () => now);
  const resumeUseCase = new ResumeMatchUseCaseImpl(
    repo,
    broadcaster,
    () => now,
  );

  const pause1 = await pauseUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    disconnectedUserId: GUEST1_UID,
  });
  assert(pause1.ok);
  broadcaster.clear();

  // GUEST1's resume loaded a context with only GUEST1 disconnected, but GUEST2's
  // pause commits first. A read-modify-write would wipe GUEST2 and resume play.
  repo.onBeforeConnectionChange = () => {
    if (!repo.match) return;
    repo.match = {
      ...repo.match,
      disconnectedUserIds: [...repo.match.disconnectedUserIds, GUEST2_UID],
    };
  };
  const resume = await resumeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
  });
  assert(resume.ok);
  assertEquals(resume.value.resumed, false);
  assertEquals(repo.match?.status, "paused");
  assertEquals(repo.match?.disconnectedUserIds, [GUEST2_UID]);
  assertEquals(
    repo.match?.pauseExpiresAt,
    "2026-12-08T18:12:00.000Z",
  );
  assertEquals(broadcaster.messages.map((m) => m.event), ["match_paused"]);
  assertEquals(repo.connectionCalls.at(-1), {
    matchId: MATCH_ID,
    userId: GUEST1_UID,
    connected: true,
    nowIso: "2026-12-08T18:10:00.000Z",
    pauseTimeoutSeconds: 120,
  });
});

Deno.test("resume by a connected player of a paused match broadcasts nothing; aborted-in-flight returns 409", async () => {
  const { repo, broadcaster } = createFixture({
    threePlayers: true,
    status: "paused",
    disconnectedUserIds: [GUEST2_UID],
  });
  const resumeUseCase = new ResumeMatchUseCaseImpl(repo, broadcaster);

  const noop = await resumeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
  });
  assert(noop.ok);
  assertEquals(noop.value.resumed, false);
  assertEquals(repo.match?.disconnectedUserIds, [GUEST2_UID]);
  assertEquals(broadcaster.messages.length, 0);

  // Match gets aborted between the context load and the locked update.
  repo.onBeforeConnectionChange = () => {
    if (!repo.match) return;
    repo.match = { ...repo.match, status: "aborted" };
  };
  const late = await resumeUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST2_UID,
  });
  assert(!late.ok);
  assertEquals(late.error.code, "MATCH_NOT_PAUSED");
  assertEquals(broadcaster.messages.length, 0);
});

Deno.test("abort matrix: timeout check, disconnected caller forbidden, guest abort returns to lobby with zero match_history", async () => {
  let currentNow = new Date("2026-12-08T18:11:59.000Z");
  const { repo, broadcaster } = createFixture({
    threePlayers: true,
    status: "paused",
    disconnectedUserIds: [GUEST1_UID],
    pausedAt: "2026-12-08T18:10:00.000Z",
    pauseExpiresAt: "2026-12-08T18:12:00.000Z",
  });
  const abortUseCase = new AbortMatchUseCaseImpl(
    repo,
    broadcaster,
    () => currentNow,
  );

  // Disconnected player cannot abort (403).
  const disconnectedCaller = await abortUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
    reason: "user_decision",
  });
  assert(!disconnectedCaller.ok);
  assertEquals(disconnectedCaller.error.code, "FORBIDDEN");

  // 1 second before expiry -> 409 PAUSE_TIMEOUT_NOT_REACHED.
  const tooEarly = await abortUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST2_UID,
    reason: "disconnect_timeout",
  });
  assert(!tooEarly.ok);
  assertEquals(tooEarly.error.code, "PAUSE_TIMEOUT_NOT_REACHED");

  // Exactly at pause_expires_at -> succeeds, removes ONLY GUEST1, keeps HOST & GUEST2 in waiting lobby.
  currentNow = new Date("2026-12-08T18:12:00.000Z");
  const aborted = await abortUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST2_UID,
    reason: "disconnect_timeout",
  });
  assert(aborted.ok);
  assertEquals(aborted.value.outcome, "aborted_to_lobby");
  if (aborted.value.outcome === "aborted_to_lobby") {
    assertEquals(aborted.value.lobby.status, "waiting");
    assertEquals(
      aborted.value.lobby.players.map((p) => p.userId),
      [HOST_UID, GUEST2_UID],
    );
  }
  assertEquals(repo.match?.status, "aborted");
  assertEquals(
    repo.match?.abortedReason,
    "disconnect_timeout" as MatchAbortReason,
  );
  assertEquals(repo.matchHistory.length, 0);

  assertEquals(broadcaster.messages.length, 2);
  assertEquals(broadcaster.messages[0]?.event, "match_aborted");
  assertEquals(broadcaster.messages[0]?.payload.removed_user_ids, [GUEST1_UID]);
  assertEquals(broadcaster.messages[1]?.event, "table_updated");
});

Deno.test("abort matrix: host disconnect abort closes table for everyone with zero match_history", async () => {
  const { repo, broadcaster } = createFixture({
    threePlayers: true,
    status: "paused",
    disconnectedUserIds: [HOST_UID],
    pausedAt: "2026-12-08T18:10:00.000Z",
    pauseExpiresAt: "2026-12-08T18:12:00.000Z",
  });
  const abortUseCase = new AbortMatchUseCaseImpl(
    repo,
    broadcaster,
    () => new Date("2026-12-08T18:10:30.000Z"),
  );

  const res = await abortUseCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
    reason: "user_decision",
  });
  assert(res.ok);
  assertEquals(res.value.outcome, "table_closed");
  assertEquals(repo.match?.status, "aborted");
  assertEquals(repo.match?.abortedReason, "host_disconnected");
  assertEquals(repo.tableStatus, "closed");
  assertEquals(repo.seatedPlayers.length, 0);
  assertEquals(repo.matchHistory.length, 0);

  assertEquals(broadcaster.messages.length, 1);
  assertEquals(broadcaster.messages[0]?.event, "table_closed");
  assertEquals(broadcaster.messages[0]?.payload.reason, "host_disconnected");
});

Deno.test("Hono app.fetch transport handles OPTIONS CORS, 401 auth, 400 Zod, 409 current_player_view, and happy routes", async () => {
  const { repo, broadcaster } = createFixture();
  const app = createGameApp({
    authOptions: {
      verifyToken: (token) => {
        if (token === "token-host") {
          return Promise.resolve({
            ok: true,
            user: {
              uid: HOST_UID,
              isAnonymous: true,
              signInProvider: "anonymous",
              role: "authenticated",
            },
          });
        }
        return Promise.resolve({ ok: false, reason: "Invalid token" });
      },
    },
    getMatchStateUseCase: new GetMatchStateUseCaseImpl(repo),
    submitMoveUseCase: new SubmitMoveUseCaseImpl(repo, broadcaster),
    pauseMatchUseCase: new PauseMatchUseCaseImpl(repo, broadcaster),
    resumeMatchUseCase: new ResumeMatchUseCaseImpl(repo, broadcaster),
    abortMatchUseCase: new AbortMatchUseCaseImpl(repo, broadcaster),
    continueRoundUseCase: new ContinueRoundUseCaseImpl(repo, broadcaster),
    playBotMoveUseCase: new PlayBotMoveUseCaseImpl(repo, broadcaster),
  });

  // 1. OPTIONS CORS preflight.
  const preflight = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/state`, { method: "OPTIONS" }),
  );
  assertEquals(preflight.status, 200);
  assertEquals(preflight.headers.get("Access-Control-Allow-Origin"), "*");

  // 2. Missing Bearer JWT -> 401 UNAUTHORIZED.
  const unauth = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/state`),
  );
  assertEquals(unauth.status, 401);
  const unauthJson = await unauth.json();
  assertEquals(unauthJson.ok, false);
  assertEquals(unauthJson.error.code, "UNAUTHORIZED");

  // 3. Invalid Zod body (empty cards array) -> 400 VALIDATION_ERROR.
  const badBody = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/play-turn`, {
      method: "POST",
      headers: {
        Authorization: "Bearer token-host",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        move_id: MOVE_ID_1,
        expected_version: 1,
        cards: [],
      }),
    }),
  );
  assertEquals(badBody.status, 400);
  const badBodyJson = await badBody.json();
  assertEquals(badBodyJson.error.code, "VALIDATION_ERROR");

  // 4. Stale expected_version -> 409 VERSION_CONFLICT with current_player_view envelope.
  const conflict = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/draw-card`, {
      method: "POST",
      headers: {
        Authorization: "Bearer token-host",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        move_id: MOVE_ID_1,
        expected_version: 99,
      }),
    }),
  );
  assertEquals(conflict.status, 409);
  const conflictJson = await conflict.json();
  assertEquals(conflictJson.ok, false);
  assertEquals(conflictJson.error.code, "VERSION_CONFLICT");
  assertEquals(conflictJson.current_player_view.state_version, 1);
  assertEquals(
    conflictJson.current_player_view.hand_channel_topic,
    buildHandChannelTopic(MATCH_ID, HOST_SECRET),
  );
  assertExists(conflictJson.server_time);

  // 5. Happy path GET state + POST play-turn wire format.
  const stateResp = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/state`, {
      headers: { Authorization: "Bearer token-host" },
    }),
  );
  assertEquals(stateResp.status, 200);
  const stateJson = await stateResp.json();
  assertEquals(stateJson.ok, true);
  assertEquals(stateJson.data.player_view.match_id, MATCH_ID);
  assertEquals(stateJson.data.player_view.view.viewer_seat_index, 0);

  const playResp = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/play-turn`, {
      method: "POST",
      headers: {
        Authorization: "Bearer token-host",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        move_id: MOVE_ID_1,
        expected_version: 1,
        cards: [{ suit: "hearts", rank: "10" }],
      }),
    }),
  );
  assertEquals(playResp.status, 200);
  const playJson = await playResp.json();
  assertEquals(playJson.ok, true);
  assertEquals(playJson.data.state_version, 2);
  assertEquals(playJson.data.idempotent_replay, false);
  assertEquals(playJson.data.events[0].type, "cards_played");

  // 6. Pause -> Resume -> Pause -> Abort through Hono transport.
  const pauseResp = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/pause`, {
      method: "POST",
      headers: {
        Authorization: "Bearer token-host",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ disconnected_user_id: GUEST1_UID }),
    }),
  );
  assertEquals(pauseResp.status, 200);
  const pauseJson = await pauseResp.json();
  assertEquals(pauseJson.data.status, "paused");
  assertEquals(pauseJson.data.pause_state.disconnected_user_ids, [GUEST1_UID]);

  const abortResp = await app.fetch(
    new Request(`http://localhost/${MATCH_ID}/abort`, {
      method: "POST",
      headers: {
        Authorization: "Bearer token-host",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ reason: "user_decision" }),
    }),
  );
  assertEquals(abortResp.status, 200);
  const abortJson = await abortResp.json();
  assertEquals(abortJson.data.outcome, "aborted_to_lobby");
  assertEquals(abortJson.data.lobby.status, "waiting");
});

Deno.test("duplicate move_id PK race during commit gracefully replays stored move", async () => {
  const { repo, broadcaster } = createFixture();
  const useCase = new SubmitMoveUseCaseImpl(repo, broadcaster);

  // Simulate another concurrent request committing MOVE_ID_1 right before our commit.
  repo.onBeforeCommit = () => {
    repo.moves.set(MOVE_ID_1, {
      moveId: MOVE_ID_1,
      matchId: MATCH_ID,
      stateVersion: 2,
      actorUserId: HOST_UID,
      actorSeatIndex: 0,
      commandType: "draw_card",
      resultEvents: [{
        type: "card_drawn",
        seatIndex: 0,
        count: 1,
        voluntary: true,
      }],
    });
    if (repo.match) {
      repo.match = { ...repo.match, stateVersion: 2 };
    }
  };

  const res = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "draw_card" },
  });
  assert(res.ok);
  assertEquals(res.value.idempotentReplay, true);
  assertEquals(res.value.stateVersion, 2);
  assertEquals(res.value.events, [
    { type: "card_drawn", seatIndex: 0, count: 1, voluntary: true },
  ]);
});

// ---------------------------------------------------------------------------
// Round-end Continue gate (`POST /:matchId/round/continue`)
// ---------------------------------------------------------------------------

const ROUND_END_NOW = new Date("2026-12-13T10:00:00.000Z");
const DEADLINE_ISO = "2026-12-13T10:01:00.000Z";

/** Host empties their hand with `10♥` on `9♥`; the guest keeps `Q♣ A♦`. */
async function endRoundFixture() {
  const fixture = createFixture({
    hands: {
      0: [{ suit: "hearts", rank: "10" }],
      1: [
        { suit: "clubs", rank: "Q" },
        { suit: "diamonds", rank: "A" },
      ],
    },
  });
  const submit = new SubmitMoveUseCaseImpl(
    fixture.repo,
    fixture.broadcaster,
    () => ROUND_END_NOW,
  );
  const res = await submit.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "play_turn", cards: [{ suit: "hearts", rank: "10" }] },
  });
  assert(res.ok);
  fixture.broadcaster.messages.length = 0;
  return fixture;
}

Deno.test("round end waits for Continue: deadline stamped, hands revealed, play blocked", async () => {
  const { repo, broadcaster } = await endRoundFixture();
  const gate = repo.privateState.session.match?.roundContinue;
  assertEquals(gate?.deadlineAt, DEADLINE_ISO);
  assertEquals(repo.privateState.session.match?.round.roundNumber, 1);

  const state = await new GetMatchStateUseCaseImpl(repo).execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
  });
  assert(state.ok);
  const view = state.value.playerView.view;
  assertEquals(view.activeSeatIndex, null);
  assertEquals(view.roundEnd?.finisherLastMove, [
    { suit: "hearts", rank: "10" },
  ]);
  assertEquals(view.roundEnd?.finalHands[1]?.length, 2);
  assertEquals(view.roundContinue?.deadlineAt, DEADLINE_ISO);

  const blocked = await new SubmitMoveUseCaseImpl(repo, broadcaster).execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
    moveId: MOVE_ID_2,
    expectedVersion: 2,
    command: { type: "draw_card" },
  });
  assert(!blocked.ok);
  assertEquals(blocked.error.code, "RULE_ROUND_AWAITING_CONTINUE");
});

Deno.test("round/continue is idempotent per seat and deals once every seat confirmed", async () => {
  const { repo, broadcaster } = await endRoundFixture();
  const useCase = new ContinueRoundUseCaseImpl(
    repo,
    broadcaster,
    () => ROUND_END_NOW,
  );

  const first = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    mode: "confirm",
  });
  assert(first.ok);
  assertEquals(first.value.stateVersion, 3);
  assertEquals(
    first.value.playerView.view.roundContinue?.confirmedSeatIndices,
    [
      0,
    ],
  );
  const update = broadcaster.messages.find(
    (m) => m.event === "round_continue_updated",
  );
  assertEquals(update?.payload.pending_seat_indices, [1]);
  assertEquals(update?.payload.deadline_at, DEADLINE_ISO);
  // 1 public update + 2 private player_state_synced.
  assertEquals(broadcaster.messages.length, 3);

  broadcaster.messages.length = 0;
  const repeat = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    mode: "confirm",
  });
  assert(repeat.ok);
  assertEquals(repeat.value.events, []);
  assertEquals(repeat.value.stateVersion, 3);
  assertEquals(broadcaster.messages.length, 0);

  const last = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: GUEST1_UID,
    mode: "confirm",
  });
  assert(last.ok);
  assertEquals(last.value.stateVersion, 4);
  assertEquals(last.value.playerView.view.roundNumber, 2);
  assertEquals(last.value.playerView.view.activeSeatIndex, 0);
  assertEquals(last.value.playerView.view.hand.length, 5);
  assertEquals(last.value.playerView.view.roundContinue, null);
  assertEquals(last.value.playerView.view.roundEnd, null);
  assertExists(broadcaster.messages.find((m) => m.event === "round_started"));
  assertEquals(repo.moves.size, 3);

  // After dealing, a late Continue just replays the current snapshot.
  const late = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    mode: "confirm",
  });
  assert(late.ok);
  assertEquals(late.value.events, []);
  assertEquals(late.value.stateVersion, 4);
});

Deno.test("AFK deadline: a state read past the deadline auto-confirms silent seats and deals", async () => {
  const { repo, broadcaster } = await endRoundFixture();
  const afterDeadline = () => new Date("2026-12-13T10:01:00.500Z");
  const continueRound = new ContinueRoundUseCaseImpl(
    repo,
    broadcaster,
    afterDeadline,
  );

  // Before the deadline a read changes nothing.
  const early = await new GetMatchStateUseCaseImpl(
    repo,
    continueRound,
    () => ROUND_END_NOW,
  ).execute({ matchId: MATCH_ID, callerUserId: GUEST1_UID });
  assert(early.ok);
  assertEquals(early.value.playerView.stateVersion, 2);

  const res = await new GetMatchStateUseCaseImpl(
    repo,
    continueRound,
    afterDeadline,
  ).execute({ matchId: MATCH_ID, callerUserId: GUEST1_UID });
  assert(res.ok);
  assertEquals(res.value.playerView.stateVersion, 3);
  assertEquals(res.value.playerView.view.roundNumber, 2);
  const update = broadcaster.messages.find(
    (m) => m.event === "round_continue_updated",
  );
  // The reading client counts as present; only the silent host is auto-confirmed.
  assertEquals(update?.payload.auto_confirmed_seat_indices, [0]);
});

Deno.test("round/continue retries a concurrent confirmation and rejects while paused", async () => {
  const { repo, broadcaster } = await endRoundFixture();
  const useCase = new ContinueRoundUseCaseImpl(
    repo,
    broadcaster,
    () => ROUND_END_NOW,
  );

  // The guest's confirmation lands first under the row lock.
  let raced = false;
  repo.onBeforeCommit = () => {
    if (raced) return;
    raced = true;
    const session = repo.privateState.session;
    const match = session.match!;
    repo.privateState = {
      ...repo.privateState,
      session: {
        ...session,
        match: {
          ...match,
          roundContinue: { ...match.roundContinue!, confirmedSeatIndices: [1] },
        },
      },
    };
    repo.match = { ...repo.match!, stateVersion: 3 };
  };
  const res = await useCase.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    mode: "confirm",
  });
  assert(res.ok);
  assertEquals(res.value.stateVersion, 4);
  assertEquals(res.value.playerView.view.roundNumber, 2);

  const paused = await endRoundFixture();
  paused.repo.match = { ...paused.repo.match!, status: "paused" };
  const pausedRes = await new ContinueRoundUseCaseImpl(
    paused.repo,
    paused.broadcaster,
  ).execute({ matchId: MATCH_ID, callerUserId: HOST_UID, mode: "confirm" });
  assert(!pausedRes.ok);
  assertEquals(pausedRes.error.code, "MATCH_PAUSED");
});

// ---------------------------------------------------------------------------
// Server bots
// ---------------------------------------------------------------------------

Deno.test("bot tick plays one command per commit: draw, then pass, then no-op on a human turn", async () => {
  const { repo, broadcaster } = createFixture({
    botAtSeat1: true,
    activeSeatIndex: 1,
  });
  const tick = new PlayBotMoveUseCaseImpl(repo, broadcaster);

  const first = await tick.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    expectedVersion: 1,
  });
  assert(first.ok);
  assertEquals(first.value.advanced, true);
  assertEquals(first.value.stateVersion, 2);
  assertEquals(first.value.events[0]?.type, "card_drawn");
  const recorded = [...repo.moves.values()][0];
  assertEquals(recorded?.actorUserId, null);
  assertEquals(recorded?.actorSeatIndex, 1);
  const turnResolved = broadcaster.messages.find((m) =>
    m.event === "turn_resolved"
  );
  assertEquals(turnResolved?.payload.actor_seat_index, 1);
  // Bots have no hand channel: only the human seat gets a private sync.
  assertEquals(
    broadcaster.messages.filter((m) => m.event === "player_state_synced")
      .length,
    1,
  );

  const second = await tick.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    expectedVersion: 2,
  });
  assert(second.ok);
  assertEquals(second.value.advanced, true);
  assertEquals(second.value.events[0]?.type, "turn_passed");
  assertEquals(second.value.playerView.view.activeSeatIndex, 0);

  const humanTurn = await tick.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    expectedVersion: 3,
  });
  assert(humanTurn.ok);
  assertEquals(humanTurn.value.advanced, false);
  assertEquals(repo.match?.stateVersion, 3);
});

Deno.test("bot tick is a harmless no-op on stale versions and rejects outsiders", async () => {
  const { repo, broadcaster } = createFixture({
    botAtSeat1: true,
    activeSeatIndex: 1,
  });
  const tick = new PlayBotMoveUseCaseImpl(repo, broadcaster);

  const stale = await tick.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    expectedVersion: 7,
  });
  assert(stale.ok);
  assertEquals(stale.value.advanced, false);
  assertEquals(stale.value.stateVersion, 1);
  assertEquals(repo.moves.size, 0);
  assertEquals(broadcaster.messages.length, 0);

  // A concurrent tick from another client won the OCC race.
  repo.forceCommitOutcome = {
    kind: "conflict",
    currentVersion: 2,
    currentStatus: "in_progress",
  };
  const raced = await tick.execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    expectedVersion: 1,
  });
  assert(raced.ok);
  assertEquals(raced.value.advanced, false);

  const outsider = await tick.execute({
    matchId: MATCH_ID,
    callerUserId: OUTSIDER_UID,
    expectedVersion: 1,
  });
  assert(!outsider.ok);
  assertEquals(outsider.error.code, "FORBIDDEN");
});

Deno.test("bot tick does nothing while paused, and bots can never be paused", async () => {
  const paused = createFixture({
    botAtSeat1: true,
    activeSeatIndex: 1,
    status: "paused",
    pausedAt: "2026-12-08T18:30:00.000Z",
    pauseExpiresAt: "2026-12-08T18:32:00.000Z",
  });
  const res = await new PlayBotMoveUseCaseImpl(
    paused.repo,
    paused.broadcaster,
  ).execute({ matchId: MATCH_ID, callerUserId: HOST_UID, expectedVersion: 1 });
  assert(res.ok);
  assertEquals(res.value.advanced, false);

  const { repo, broadcaster } = createFixture({ botAtSeat1: true });
  const pause = await new PauseMatchUseCaseImpl(repo, broadcaster).execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    disconnectedUserId: BOT_UID,
  });
  assert(!pause.ok);
  assertEquals(pause.error.code, "VALIDATION_ERROR");
});

Deno.test("round end pre-confirms bot seats so the host's Continue deals the next round", async () => {
  const { repo, broadcaster } = createFixture({
    botAtSeat1: true,
    hands: {
      0: [{ suit: "hearts", rank: "10" }],
      1: [
        { suit: "clubs", rank: "Q" },
        { suit: "diamonds", rank: "A" },
      ],
    },
  });
  const played = await new SubmitMoveUseCaseImpl(repo, broadcaster).execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "play_turn", cards: [{ suit: "hearts", rank: "10" }] },
  });
  assert(played.ok);
  assertEquals(
    repo.privateState.session.match?.roundContinue?.confirmedSeatIndices,
    [1],
  );

  const cont = await new ContinueRoundUseCaseImpl(repo, broadcaster).execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    mode: "confirm",
  });
  assert(cont.ok);
  assert(cont.value.events.some((e) => e.type === "round_started"));
  assertEquals(repo.privateState.session.match?.roundContinue, null);
  assertEquals(repo.privateState.session.match?.round.roundNumber, 2);
});

Deno.test("finished bot match: history lists humans only and is flagged with_bots", async () => {
  const { repo, broadcaster } = createFixture({
    botAtSeat1: true,
    matchScores: { 0: 0, 1: 120 },
    hands: {
      0: [{ suit: "hearts", rank: "10" }],
      1: [
        { suit: "clubs", rank: "Q" },
        { suit: "diamonds", rank: "A" },
      ],
    },
  });
  const res = await new SubmitMoveUseCaseImpl(repo, broadcaster).execute({
    matchId: MATCH_ID,
    callerUserId: HOST_UID,
    moveId: MOVE_ID_1,
    expectedVersion: 1,
    command: { type: "play_turn", cards: [{ suit: "hearts", rank: "10" }] },
  });
  assert(res.ok);
  assertEquals(repo.match?.status, "finished");
  const entry = repo.matchHistory[0];
  assertExists(entry);
  assertEquals(entry.participantUserIds, [HOST_UID]);
  assertEquals(entry.summary.withBots, true);
  assertEquals(entry.summary.players.map((p) => p.isBot), [false, true]);
  const serialized = serializeMatchHistorySummary(entry.summary);
  assertEquals(serialized.with_bots, true);
});

Deno.test("POST /bot-move returns the snake_case tick envelope", async () => {
  const { repo, broadcaster } = createFixture({
    botAtSeat1: true,
    activeSeatIndex: 1,
  });
  const app = createGameApp({
    authOptions: {
      verifyToken: () =>
        Promise.resolve({
          ok: true,
          user: {
            uid: HOST_UID,
            isAnonymous: true,
            signInProvider: "anonymous",
            role: "authenticated",
          },
        }),
    },
    getMatchStateUseCase: new GetMatchStateUseCaseImpl(repo),
    submitMoveUseCase: new SubmitMoveUseCaseImpl(repo, broadcaster),
    pauseMatchUseCase: new PauseMatchUseCaseImpl(repo, broadcaster),
    resumeMatchUseCase: new ResumeMatchUseCaseImpl(repo, broadcaster),
    abortMatchUseCase: new AbortMatchUseCaseImpl(repo, broadcaster),
    continueRoundUseCase: new ContinueRoundUseCaseImpl(repo, broadcaster),
    playBotMoveUseCase: new PlayBotMoveUseCaseImpl(repo, broadcaster),
  });
  const post = (body: unknown) =>
    app.fetch(
      new Request(`http://localhost/${MATCH_ID}/bot-move`, {
        method: "POST",
        headers: {
          Authorization: "Bearer token-host",
          "Content-Type": "application/json",
        },
        body: JSON.stringify(body),
      }),
    );

  const invalid = await post({});
  assertEquals(invalid.status, 400);

  const ok200 = await post({ expected_version: 1 });
  assertEquals(ok200.status, 200);
  const { data } = await ok200.json();
  assertEquals(data.advanced, true);
  assertEquals(data.state_version, 2);
  assertEquals(data.player_view.view.players[1].is_bot, true);
  assertEquals(data.player_view.view.players[0].is_bot, false);
});
