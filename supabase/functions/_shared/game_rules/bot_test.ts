import { assert, assertEquals } from "@std/assert";
import {
  applyDrawCard,
  applyPassTurn,
  applyTurn,
  type BotCommand,
  type Card,
  chooseBotCommand,
  confirmRoundContinue,
  createSeededPrng,
  createTableSession,
  type PlayerSeat,
  type Rank,
  type RoundState,
  type RuleResult,
  startFirstMatch,
  startNextMatch,
  type Suit,
  type TableSessionState,
  type TurnResolution,
  withBotRoundContinueConfirmations,
} from "./index.ts";

const c = (rank: Rank, suit: Suit): Card => ({ rank, suit });

function botSeats(count: number): PlayerSeat[] {
  return Array.from({ length: count }, (_, i) => ({
    seatIndex: i,
    userId: `bot:${1000 + i}`,
    displayName: `Bot_${1000 + i}`,
    isBot: true,
  }));
}

/** Builds a 2-seat in-progress session with a hand-crafted round for seat 0. */
function craftedSession(params: {
  readonly hand: readonly Card[];
  readonly top: Card;
  readonly activeSuit?: Suit;
  readonly consecutive?: number;
  readonly hasDrawn?: boolean;
  readonly opponentHand?: readonly Card[];
  readonly seats?: number;
}): TableSessionState {
  const seatCount = params.seats ?? 2;
  const hands: Record<number, readonly Card[]> = { 0: params.hand };
  for (let i = 1; i < seatCount; i++) {
    hands[i] = params.opponentHand ?? [c("9", "clubs"), c("10", "clubs")];
  }
  const round: RoundState = {
    roundNumber: 1,
    drawDeck: [c("K", "spades"), c("8", "hearts"), c("Q", "diamonds")],
    discardPile: [params.top],
    activeSuit: params.activeSuit ?? params.top.suit,
    topRank: params.top.rank,
    consecutiveSameRankCount: params.consecutive ?? 1,
    hands,
    activeSeatIndex: 0,
    hasDrawnThisTurn: params.hasDrawn ?? false,
    uncoveredSixPending: false,
    lastActorSeatIndex: null,
  };
  const scores: Record<number, number> = {};
  for (let i = 0; i < seatCount; i++) scores[i] = 0;
  return {
    tableId: "t",
    hostUserId: "bot:1000",
    status: "playing",
    seats: botSeats(seatCount),
    tableLosses: { ...scores },
    match: {
      matchNumber: 1,
      status: "in_progress",
      matchScores: scores,
      winnerSeatIndex: null,
      loserSeatIndices: [],
      round,
    },
  };
}

function choose(session: TableSessionState, seed = 7): BotCommand {
  const res = chooseBotCommand(session, 0, createSeededPrng(seed));
  assert(res.ok, res.ok ? "" : res.message);
  return res.value;
}

function applyBotCommand(
  session: TableSessionState,
  seatIndex: number,
  command: BotCommand,
  seed: number,
): RuleResult<TurnResolution> {
  const rng = createSeededPrng(seed);
  switch (command.type) {
    case "play_turn":
      return applyTurn(session, seatIndex, {
        cards: command.cards,
        ...(command.declaredSuit !== undefined
          ? { declaredSuit: command.declaredSuit }
          : {}),
      }, rng);
    case "draw_card":
      return applyDrawCard(session, seatIndex, rng);
    case "pass_turn":
      return applyPassTurn(session, seatIndex);
  }
}

Deno.test("bot finishes the round when its whole hand is playable", () => {
  const cmd = choose(craftedSession({
    hand: [c("6", "spades"), c("9", "spades")],
    top: c("K", "spades"),
  }));
  assertEquals(cmd, {
    type: "play_turn",
    cards: [c("6", "spades"), c("9", "spades")],
  });
});

Deno.test("bot prefers finishing on a Jack and declares a suit", () => {
  const cmd = choose(craftedSession({
    hand: [c("J", "hearts")],
    top: c("9", "clubs"),
  }));
  assert(cmd.type === "play_turn");
  assertEquals(cmd.cards, [c("J", "hearts")]);
  assert(cmd.declaredSuit !== undefined);
});

Deno.test("bot dumps the highest-penalty card and chains same ranks", () => {
  const single = choose(craftedSession({
    hand: [c("9", "clubs"), c("K", "clubs"), c("6", "diamonds")],
    top: c("Q", "clubs"),
  }));
  assert(single.type === "play_turn");
  assertEquals(single.cards[0], c("K", "clubs"));

  const chain = choose(craftedSession({
    hand: [c("K", "clubs"), c("K", "hearts"), c("9", "diamonds")],
    top: c("Q", "clubs"),
  }));
  assert(chain.type === "play_turn");
  assertEquals(chain.cards.length, 2);
  assert(chain.cards.every((card) => card.rank === "K"));
});

Deno.test("bot covers a played 6 instead of leaving it uncovered", () => {
  const cmd = choose(craftedSession({
    hand: [c("6", "hearts"), c("10", "hearts"), c("Q", "spades")],
    top: c("9", "hearts"),
  }));
  assert(cmd.type === "play_turn");
  const last = cmd.cards[cmd.cards.length - 1];
  assert(last !== undefined && last.rank !== "6");
});

Deno.test("bot keeps a Jack: draws first, plays it only after drawing", () => {
  const before = choose(craftedSession({
    hand: [c("J", "hearts"), c("10", "diamonds"), c("Q", "diamonds")],
    top: c("9", "clubs"),
  }));
  assertEquals(before, { type: "draw_card" });

  const after = choose(craftedSession({
    hand: [c("J", "hearts"), c("10", "diamonds"), c("Q", "diamonds")],
    top: c("9", "clubs"),
    hasDrawn: true,
  }));
  assert(after.type === "play_turn");
  assertEquals(after.cards, [c("J", "hearts")]);
  assertEquals(after.declaredSuit, "diamonds");
});

Deno.test("bot lands «Bridge!» on the fourth same-rank card", () => {
  const cmd = choose(craftedSession({
    hand: [c("Q", "hearts"), c("9", "diamonds")],
    top: c("Q", "spades"),
    consecutive: 3,
  }));
  assert(cmd.type === "play_turn");
  assertEquals(cmd.cards, [c("Q", "hearts")]);
});

Deno.test("bot draws, then passes when nothing is playable", () => {
  const session = craftedSession({
    hand: [c("10", "diamonds"), c("Q", "diamonds")],
    top: c("9", "clubs"),
  });
  assertEquals(choose(session), { type: "draw_card" });
  assertEquals(
    choose(craftedSession({
      hand: [c("10", "diamonds"), c("Q", "diamonds")],
      top: c("9", "clubs"),
      hasDrawn: true,
    })),
    { type: "pass_turn" },
  );
});

Deno.test("bot refuses to act when it is not its turn", () => {
  const session = craftedSession({
    hand: [c("9", "clubs")],
    top: c("9", "hearts"),
  });
  const wrongSeat = chooseBotCommand(session, 1, createSeededPrng(1));
  assert(!wrongSeat.ok);
  assertEquals(wrongSeat.code, "NOT_ACTIVE_PLAYER");
});

Deno.test("bot is deterministic for the same state and seed", () => {
  const session = craftedSession({
    hand: [c("9", "hearts"), c("9", "spades"), c("10", "hearts")],
    top: c("9", "diamonds"),
    seats: 3,
  });
  for (let seed = 1; seed < 20; seed++) {
    assertEquals(choose(session, seed), choose(session, seed));
  }
});

Deno.test("withBotRoundContinueConfirmations pre-confirms only bot seats", () => {
  const base = craftedSession({
    hand: [c("9", "clubs")],
    top: c("9", "hearts"),
  });
  const seats: PlayerSeat[] = [
    { seatIndex: 0, userId: "human", displayName: "Guest_0001" },
    { seatIndex: 1, userId: "bot:1001", displayName: "Bot_1001", isBot: true },
  ];
  const match = base.match;
  assert(match !== null);
  const session: TableSessionState = {
    ...base,
    seats,
    match: {
      ...match,
      roundContinue: {
        nextRoundLeadSeat: 0,
        confirmedSeatIndices: [],
        deadlineAt: null,
      },
    },
  };
  const stamped = withBotRoundContinueConfirmations(session);
  assertEquals(stamped.match?.roundContinue?.confirmedSeatIndices, [1]);
  // The human's confirmation now deals the next round immediately.
  const dealt = confirmRoundContinue(stamped, 0, createSeededPrng(3));
  assert(dealt.ok);
  assertEquals(dealt.value.session.match?.roundContinue, null);
  assertEquals(dealt.value.session.match?.round.roundNumber, 2);
});

/**
 * Property test: bot-only tables of 2–4 seats play whole matches. Every bot
 * command must be accepted by the authoritative engine, and every match must
 * finish (no stalls or infinite draw/pass loops).
 */
Deno.test("bot-only matches always progress legally to a finished match", () => {
  for (let seed = 1; seed <= 60; seed++) {
    const seatCount = 2 + (seed % 3);
    const created = createTableSession({
      tableId: `t-${seed}`,
      hostUserId: "bot:1000",
      seats: botSeats(seatCount),
    });
    assert(created.ok);
    const started = startFirstMatch(created.value, seed);
    assert(started.ok);
    let session = started.value;
    let steps = 0;
    let matchesFinished = 0;

    while (matchesFinished < 1) {
      steps += 1;
      assert(steps < 20000, `seed ${seed}: match did not finish`);
      const match = session.match;
      assert(match !== null);
      if (match.status === "finished") {
        matchesFinished += 1;
        break;
      }
      if (match.roundContinue) {
        // All-bot table: nobody is left to "press" Continue, so deal as the
        // AFK deadline would (humans trigger the deal in real games).
        const confirmed = confirmRoundContinue(
          session,
          0,
          createSeededPrng(seed + steps),
          { autoConfirmAll: true },
        );
        assert(confirmed.ok);
        session = confirmed.value.session;
        continue;
      }
      const seat = match.round.activeSeatIndex;
      const cmdRes = chooseBotCommand(
        session,
        seat,
        createSeededPrng(seed * 7919 + steps),
      );
      assert(cmdRes.ok, cmdRes.ok ? "" : cmdRes.message);
      const applied = applyBotCommand(
        session,
        seat,
        cmdRes.value,
        seed * 104729 + steps,
      );
      assert(
        applied.ok,
        applied.ok
          ? ""
          : `seed ${seed}: ${applied.code} for ${JSON.stringify(cmdRes.value)}`,
      );
      session = applied.value.session;
    }

    // Play Again path stays healthy with bots.
    const next = startNextMatch(session, seed + 1);
    assert(next.ok);
  }
});
