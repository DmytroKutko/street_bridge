import {
  applyDrawCard,
  applyTurn,
  type Card,
  confirmRoundContinue,
  createSeededPrng,
  type PlayerSeat,
  type Rank,
  sanitizeViewForPlayer,
  type Suit,
  type TableSessionState,
  withRoundContinueDeadline,
} from "./index.ts";

function assert(condition: boolean, message: string): void {
  if (!condition) throw new Error(`Assertion failed: ${message}`);
}

function assertEqual<T>(actual: T, expected: T, label: string): void {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(
      `${label}: expected ${JSON.stringify(expected)}, got ${
        JSON.stringify(actual)
      }`,
    );
  }
}

function card(rank: Rank, suit: Suit): Card {
  return { rank, suit };
}

function seats(count: number): readonly PlayerSeat[] {
  return Array.from({ length: count }, (_, i) => ({
    seatIndex: i,
    userId: `uid-${i}`,
    displayName: `Guest_000${i}`,
  }));
}

/** Seat 0 holds only `9♦` on a `10♦` top card: playing it empties the hand. */
function sessionAboutToEnd(seatCount = 3): TableSessionState {
  const s = seats(seatCount);
  const zero: Record<number, number> = {};
  for (const seat of s) zero[seat.seatIndex] = 0;
  const hands: Record<number, readonly Card[]> = {
    0: [card("9", "diamonds")],
    1: [card("A", "hearts"), card("K", "spades")],
    2: [card("10", "clubs")],
  };
  return {
    tableId: "table-test",
    hostUserId: "uid-0",
    status: "playing",
    seats: s,
    tableLosses: { ...zero },
    match: {
      matchNumber: 1,
      status: "in_progress",
      matchScores: { ...zero },
      winnerSeatIndex: null,
      loserSeatIndices: [],
      round: {
        roundNumber: 3,
        drawDeck: [card("6", "spades"), card("7", "spades")],
        discardPile: [card("10", "diamonds")],
        activeSuit: "diamonds",
        topRank: "10",
        consecutiveSameRankCount: 1,
        hands,
        activeSeatIndex: 0,
        hasDrawnThisTurn: false,
        uncoveredSixPending: false,
        lastActorSeatIndex: null,
      },
    },
  };
}

function endRound(): TableSessionState {
  const res = applyTurn(
    sessionAboutToEnd(),
    0,
    { cards: [card("9", "diamonds")] },
    createSeededPrng(1),
  );
  assert(res.ok, "finishing move accepted");
  if (!res.ok) throw new Error(res.message);
  return res.value.session;
}

Deno.test("round end parks the match in the continue gate with revealed hands", () => {
  const ended = endRound();
  const match = ended.match!;
  assertEqual(ended.status, "playing", "table keeps playing");
  assertEqual(match.round.roundNumber, 3, "next round not dealt yet");
  assertEqual(match.roundContinue?.nextRoundLeadSeat, 0, "finisher leads");
  assertEqual(match.roundContinue?.confirmedSeatIndices, [], "no confirms");
  assertEqual(match.lastRoundEnd?.finisherLastMove, [
    card("9", "diamonds"),
  ], "last move kept in play order");
  assertEqual(match.lastRoundEnd?.finalHands[1], [
    card("A", "hearts"),
    card("K", "spades"),
  ], "remaining hand of seat 1");

  const view = sanitizeViewForPlayer(ended, 2);
  assert(view.ok, "view builds");
  if (!view.ok) return;
  assertEqual(view.value.activeSeatIndex, null, "nobody holds the turn");
  assertEqual(view.value.roundEnd?.finalHands[1]?.length, 2, "hands revealed");

  const blocked = applyDrawCard(ended, 0, createSeededPrng(2));
  assert(!blocked.ok, "gameplay is blocked while awaiting");
  if (!blocked.ok) {
    assertEqual(blocked.code, "ROUND_AWAITING_CONTINUE", "error code");
  }
});

Deno.test("confirmations are idempotent and deal the next round once all seats confirm", () => {
  let session = withRoundContinueDeadline(endRound(), "2026-12-13T10:00:00Z");
  assertEqual(
    session.match?.roundContinue?.deadlineAt,
    "2026-12-13T10:00:00Z",
    "deadline stamped",
  );

  const first = confirmRoundContinue(session, 1, createSeededPrng(3));
  assert(first.ok, "seat 1 confirms");
  if (!first.ok) return;
  session = first.value.session;
  assertEqual(first.value.events, [{
    type: "round_continue_updated",
    roundNumber: 3,
    confirmedSeatIndices: [1],
    pendingSeatIndices: [0, 2],
    autoConfirmedSeatIndices: [],
  }], "confirmation event");

  const again = confirmRoundContinue(session, 1, createSeededPrng(3));
  assert(again.ok, "repeat confirm ok");
  if (!again.ok) return;
  assertEqual(again.value.events, [], "repeat confirm is a no-op");
  assert(again.value.session === session, "state untouched");

  const second = confirmRoundContinue(session, 0, createSeededPrng(3));
  assert(second.ok, "seat 0 confirms");
  if (!second.ok) return;
  session = second.value.session;
  assertEqual(session.match?.round.roundNumber, 3, "still waiting for seat 2");

  const last = confirmRoundContinue(session, 2, createSeededPrng(3));
  assert(last.ok, "seat 2 confirms");
  if (!last.ok) return;
  const dealt = last.value.session.match!;
  assertEqual(dealt.round.roundNumber, 4, "round 4 dealt");
  assertEqual(dealt.round.activeSeatIndex, 0, "previous winner leads");
  assertEqual(dealt.roundContinue, null, "gate cleared");
  assertEqual(
    last.value.events.map((e) => e.type),
    ["round_continue_updated", "round_started"],
    "events",
  );
  for (const seat of last.value.session.seats) {
    assertEqual(dealt.round.hands[seat.seatIndex]?.length, 5, "5-card deal");
  }
});

Deno.test("AFK deadline auto-confirms every silent seat and deals", () => {
  const res = confirmRoundContinue(endRound(), 2, createSeededPrng(4), {
    autoConfirmAll: true,
  });
  assert(res.ok, "auto-confirm ok");
  if (!res.ok) return;
  const update = res.value.events[0];
  assert(update?.type === "round_continue_updated", "update event");
  if (update?.type === "round_continue_updated") {
    assertEqual(update.autoConfirmedSeatIndices, [0, 1], "silent seats");
  }
  assertEqual(res.value.session.match?.round.roundNumber, 4, "dealt");
});

Deno.test("Bridge! and deck exhaustion never expose a last move", () => {
  const base = sessionAboutToEnd(2);
  const exhausted: TableSessionState = {
    ...base,
    match: {
      ...base.match!,
      round: { ...base.match!.round, drawDeck: [], discardPile: [] },
    },
  };
  const res = applyDrawCard(exhausted, 0, createSeededPrng(5));
  assert(res.ok, "draw ends the round");
  if (!res.ok) return;
  const ended = res.value.events.find((e) => e.type === "round_ended");
  assert(ended?.type === "round_ended", "round_ended present");
  if (ended?.type === "round_ended") {
    assertEqual(ended.reason, "deck_exhausted", "reason");
    assertEqual(ended.finisherLastMove, null, "no last move");
    assertEqual(ended.finalHands[0], [card("9", "diamonds")], "hand shown");
  }
});

Deno.test("continue is rejected when no round is waiting", () => {
  const res = confirmRoundContinue(
    sessionAboutToEnd(),
    0,
    createSeededPrng(6),
  );
  assert(!res.ok, "rejected");
  if (!res.ok) assertEqual(res.code, "ROUND_NOT_AWAITING_CONTINUE", "code");
});
