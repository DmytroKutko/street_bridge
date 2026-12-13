import {
  applyDrawCard,
  applyPassTurn,
  applyRoundScoring,
  applyTurn,
  calculateHandPenalty,
  canCommitTurn,
  type Card,
  cardKey,
  confirmRoundContinue,
  createDeck36,
  createSeededPrng,
  createTableSession,
  dealRound,
  drawCardsWithReshuffle,
  getCardPenalty,
  getSelectableNextCards,
  type PlayerSeat,
  type Rank,
  type RoundState,
  sanitizeViewForPlayer,
  shuffleCards,
  startFirstMatch,
  startNextMatch,
  type Suit,
  type TableSessionState,
  validateTurnSequence,
} from "./index.ts";
import testVectors from "./test_vectors.json" with { type: "json" };

function assert(condition: boolean, message: string): void {
  if (!condition) {
    throw new Error(`Assertion failed: ${message}`);
  }
}

function assertEqual<T>(actual: T, expected: T, label: string): void {
  if (actual !== expected) {
    throw new Error(
      `${label}: expected ${JSON.stringify(expected)}, got ${
        JSON.stringify(actual)
      }`,
    );
  }
}

function assertDeepEqual(
  actual: unknown,
  expected: unknown,
  label: string,
): void {
  const a = JSON.stringify(actual);
  const b = JSON.stringify(expected);
  if (a !== b) {
    throw new Error(`${label}:\n  expected: ${b}\n  actual:   ${a}`);
  }
}

function card(rank: Rank, suit: Suit): Card {
  return { rank, suit };
}

function makeSeats(count: number): readonly PlayerSeat[] {
  return Array.from({ length: count }, (_, idx) => ({
    seatIndex: idx,
    userId: `uid-${idx}`,
    displayName: `Guest_${1000 + idx}`,
  }));
}

interface RawCard {
  readonly suit: string;
  readonly rank: string;
}

function toCardList(raw: readonly RawCard[]): readonly Card[] {
  return raw.map((c) => ({ suit: c.suit as Suit, rank: c.rank as Rank }));
}

function toNumberRecord(
  raw: Readonly<Record<string, number | undefined>>,
): Record<number, number> {
  const out: Record<number, number> = {};
  for (const [k, v] of Object.entries(raw)) {
    if (v !== undefined) {
      out[Number(k)] = v;
    }
  }
  return out;
}

function toHandsRecord(
  raw: Readonly<Record<string, readonly RawCard[] | undefined>>,
): Record<number, readonly Card[]> {
  const out: Record<number, readonly Card[]> = {};
  for (const [k, v] of Object.entries(raw)) {
    if (v !== undefined) {
      out[Number(k)] = toCardList(v);
    }
  }
  return out;
}

function makeCustomSession(params: {
  readonly seatCount: number;
  readonly activeSeatIndex: number;
  readonly activeSuit: Suit;
  readonly topRank: Rank;
  readonly consecutiveSameRankCount?: number;
  readonly hands: Readonly<Record<number, readonly Card[]>>;
  readonly drawDeck: readonly Card[];
  readonly discardPile?: readonly Card[];
  readonly matchScores?: Readonly<Record<number, number>>;
  readonly tableLosses?: Readonly<Record<number, number>>;
  readonly hasDrawnThisTurn?: boolean;
  readonly uncoveredSixPending?: boolean;
}): TableSessionState {
  const seats = makeSeats(params.seatCount);
  const zeroScores: Record<number, number> = {};
  for (const s of seats) zeroScores[s.seatIndex] = 0;

  return {
    tableId: "table-test",
    hostUserId: "uid-0",
    status: "playing",
    seats,
    tableLosses: params.tableLosses ?? { ...zeroScores },
    match: {
      matchNumber: 1,
      status: "in_progress",
      matchScores: params.matchScores ?? { ...zeroScores },
      winnerSeatIndex: null,
      loserSeatIndices: [],
      round: {
        roundNumber: 1,
        drawDeck: params.drawDeck,
        discardPile: params.discardPile ?? [
          { suit: params.activeSuit, rank: params.topRank },
        ],
        activeSuit: params.activeSuit,
        topRank: params.topRank,
        consecutiveSameRankCount: params.consecutiveSameRankCount ?? 1,
        hands: params.hands,
        activeSeatIndex: params.activeSeatIndex,
        hasDrawnThisTurn: params.hasDrawnThisTurn ?? false,
        uncoveredSixPending: params.uncoveredSixPending ?? false,
        lastActorSeatIndex: null,
      },
    },
  };
}

// ---------------------------------------------------------------------------
// 1. Shared JSON Test Vector Suite (Cross-Runtime Parity Contract)
// ---------------------------------------------------------------------------

Deno.test("test_vectors.json: deckAndDeal vectors", () => {
  const deck = createDeck36();
  assertEqual(
    deck.length,
    testVectors.deckAndDeal.expectedDeckSize,
    "deck size",
  );
  assertEqual(new Set(deck.map(cardKey)).size, 36, "all 36 cards unique");

  for (const vector of testVectors.deckAndDeal.deals) {
    const seats = makeSeats(vector.seatCount);
    const dealA = dealRound({
      seats,
      roundNumber: 1,
      startingSeatIndex: vector.startingSeatIndex,
      seed: vector.seed,
    });
    const dealB = dealRound({
      seats,
      roundNumber: 1,
      startingSeatIndex: vector.startingSeatIndex,
      seed: vector.seed,
    });
    assert(dealA.ok && dealB.ok, `${vector.name} succeeds`);
    if (!dealA.ok || !dealB.ok) return;

    assertDeepEqual(dealA.value, dealB.value, `${vector.name} deterministic`);
    assertEqual(
      dealA.value.drawDeck.length,
      vector.expectedDrawDeckCount,
      `${vector.name} drawDeck count`,
    );
    assertEqual(
      dealA.value.discardPile.length,
      vector.expectedDiscardCount,
      `${vector.name} discard count`,
    );
    assertEqual(
      dealA.value.consecutiveSameRankCount,
      1,
      `${vector.name} initial consecutive count`,
    );
    assertEqual(
      dealA.value.uncoveredSixPending,
      false,
      `${vector.name} no opening uncovered 6`,
    );
    for (const seat of seats) {
      assertEqual(
        dealA.value.hands[seat.seatIndex]?.length,
        testVectors.deckAndDeal.expectedCardsPerHand,
        `${vector.name} hand size seat ${seat.seatIndex}`,
      );
    }
  }
});

Deno.test("test_vectors.json: sequenceValidation vectors", () => {
  for (const vector of testVectors.sequenceValidation) {
    const hand = toCardList(vector.hand);
    const draftCards = toCardList(vector.draftCards);
    const declaredSuit = "declaredSuit" in vector
      ? (vector.declaredSuit as Suit)
      : undefined;

    const hands: Record<number, readonly Card[]> = { 0: hand };
    for (let i = 1; i < vector.seatCount; i += 1) {
      hands[i] = [card("9", "clubs")];
    }

    const round: RoundState = {
      roundNumber: 1,
      drawDeck: [],
      discardPile: [
        { suit: vector.activeSuit as Suit, rank: vector.topRank as Rank },
      ],
      activeSuit: vector.activeSuit as Suit,
      topRank: vector.topRank as Rank,
      consecutiveSameRankCount: vector.consecutiveSameRankCount,
      hands,
      activeSeatIndex: 0,
      hasDrawnThisTurn: false,
      uncoveredSixPending: false,
      lastActorSeatIndex: null,
    };

    const canCommit = canCommitTurn(
      round,
      vector.seatCount,
      hand,
      draftCards,
      declaredSuit,
    );
    assertEqual(canCommit, vector.expectedCanCommit, `${vector.name} commit`);

    if ("expectedErrorCode" in vector && vector.expectedErrorCode) {
      const validation = validateTurnSequence(
        round,
        vector.seatCount,
        hand,
        draftCards,
        declaredSuit,
      );
      assert(!validation.ok, `${vector.name} expected error`);
      if (!validation.ok) {
        assertEqual(
          validation.code,
          vector.expectedErrorCode,
          `${vector.name} errorCode`,
        );
      }
    }

    if (
      "expectedSelectableAfterDraft" in vector &&
      vector.expectedSelectableAfterDraft !== undefined
    ) {
      const selectable = getSelectableNextCards(round, hand, draftCards);
      assertDeepEqual(
        selectable.map(cardKey).sort(),
        toCardList(vector.expectedSelectableAfterDraft).map(cardKey).sort(),
        `${vector.name} selectable next cards`,
      );
    }
  }
});

Deno.test("test_vectors.json: turnResolution vectors", () => {
  for (const vector of testVectors.turnResolution) {
    const session = makeCustomSession({
      seatCount: vector.seatCount,
      activeSeatIndex: vector.activeSeatIndex,
      activeSuit: vector.activeSuit as Suit,
      topRank: vector.topRank as Rank,
      consecutiveSameRankCount: vector.consecutiveSameRankCount,
      hands: toHandsRecord(vector.hands),
      drawDeck: toCardList(vector.drawDeck),
    });

    const result = applyTurn(
      session,
      vector.activeSeatIndex,
      { cards: toCardList(vector.command.cards) },
      createSeededPrng(42),
    );
    assert(result.ok, `${vector.name} applyTurn succeeded`);
    if (!result.ok) return;

    const { session: nextSession, events } = result.value;
    const roundEndEvent = events.find((e) => e.type === "round_ended");

    if (vector.expectedRoundEnded) {
      assert(roundEndEvent !== undefined, `${vector.name} round_ended emitted`);
      if (roundEndEvent?.type === "round_ended") {
        assertEqual(
          roundEndEvent.reason,
          vector.expectedRoundEndReason,
          `${vector.name} round end reason`,
        );
        assertDeepEqual(
          roundEndEvent.updatedMatchScores,
          toNumberRecord(vector.expectedUpdatedMatchScores!),
          `${vector.name} updatedMatchScores`,
        );
      }
      if (roundEndEvent?.type === "round_ended") {
        assertDeepEqual(
          roundEndEvent.finisherLastMove,
          vector.expectedFinisherLastMove === null
            ? null
            : toCardList(vector.expectedFinisherLastMove ?? []),
          `${vector.name} finisherLastMove`,
        );
        assertDeepEqual(
          roundEndEvent.finalHands,
          nextSession.match?.round.hands,
          `${vector.name} finalHands`,
        );
      }
      // The next round is dealt only after every seat confirms Continue.
      let gated = nextSession;
      for (const seat of gated.seats) {
        const confirmed = confirmRoundContinue(
          gated,
          seat.seatIndex,
          createSeededPrng(7),
        );
        assert(confirmed.ok, `${vector.name} continue seat ${seat.seatIndex}`);
        if (!confirmed.ok) return;
        gated = confirmed.value.session;
      }
      assertEqual(
        gated.match?.round.roundNumber,
        2,
        `${vector.name} round 2 dealt after all continues`,
      );
      assertEqual(
        gated.match?.round.activeSeatIndex,
        vector.expectedNextRoundLeadSeat,
        `${vector.name} next round lead seat`,
      );
    } else {
      assertEqual(
        roundEndEvent,
        undefined,
        `${vector.name} round should continue`,
      );
      assertEqual(
        nextSession.match?.round.activeSeatIndex,
        vector.expectedNextActiveSeatIndex,
        `${vector.name} nextActiveSeatIndex`,
      );
      const expectedCounts = toNumberRecord(vector.expectedHandCounts!);
      for (const [seatStr, expectedCount] of Object.entries(expectedCounts)) {
        const seatIndex = Number(seatStr);
        assertEqual(
          nextSession.match?.round.hands[seatIndex]?.length,
          expectedCount,
          `${vector.name} seat ${seatIndex} hand count`,
        );
      }
    }
  }
});

Deno.test("test_vectors.json: scoring vectors", () => {
  for (const vector of testVectors.scoring) {
    const res = applyRoundScoring({
      matchScores: toNumberRecord(vector.matchScores),
      hands: toHandsRecord(vector.hands),
      finishedBySeatIndex: vector.finishedBySeatIndex,
      trailingJackCount: vector.trailingJackCount,
    });

    assertDeepEqual(
      res.updatedMatchScores,
      toNumberRecord(vector.expectedUpdatedMatchScores),
      `${vector.name} updatedMatchScores`,
    );
    assertDeepEqual(
      res.resetToZeroSeatIndices,
      vector.expectedResetSeats,
      `${vector.name} reset seats`,
    );
    assertEqual(
      res.matchEnded,
      vector.expectedMatchEnded,
      `${vector.name} matchEnded`,
    );
    if (vector.expectedMatchEnded) {
      assertEqual(
        res.matchEndReason,
        vector.expectedMatchEndReason,
        `${vector.name} matchEndReason`,
      );
      assertEqual(
        res.winnerSeatIndex,
        vector.expectedWinnerSeatIndex,
        `${vector.name} winnerSeatIndex`,
      );
      assertDeepEqual(
        res.loserSeatIndices,
        vector.expectedLoserSeatIndices,
        `${vector.name} loserSeatIndices`,
      );
    }
  }
});

// ---------------------------------------------------------------------------
// 2. Deep Engine Invariants & Edge-Case Suite
// ---------------------------------------------------------------------------

Deno.test("PRNG & shuffle are strictly deterministic across identical seeds", () => {
  const deck = createDeck36();
  const s1 = shuffleCards(deck, createSeededPrng(99999));
  const s2 = shuffleCards(deck, createSeededPrng(99999));
  const s3 = shuffleCards(deck, createSeededPrng(12345));

  assertDeepEqual(s1, s2, "same seed produces identical shuffle");
  assert(
    JSON.stringify(s1) !== JSON.stringify(s3),
    "different seed produces different shuffle",
  );
  assertEqual(
    deck.filter((c) => c.rank === "6").length,
    4,
    "exactly four 6s in deck",
  );
});

Deno.test("in-turn extra-turn loop: full step-by-step selectable cards & turn passing", () => {
  const hand = [
    card("7", "spades"),
    card("7", "hearts"),
    card("A", "hearts"),
    card("A", "diamonds"),
    card("9", "diamonds"),
    card("K", "hearts"),
  ];
  const session = makeCustomSession({
    seatCount: 3,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "10",
    hands: {
      0: hand,
      1: [card("9", "clubs")],
      2: [card("10", "clubs")],
    },
    drawDeck: [
      card("8", "spades"),
      card("8", "hearts"),
      card("8", "diamonds"),
      card("8", "clubs"),
      card("9", "spades"),
    ],
  });
  const round = session.match!.round;

  // Step 1: after [7S], only 7H is selectable (1 skip < 2 opponents).
  assertDeepEqual(
    getSelectableNextCards(round, hand, [card("7", "spades")]).map(cardKey),
    [cardKey(card("7", "hearts"))],
    "after 1st seven, only another 7 is selectable",
  );

  // Step 2: after [7S, 7H], 2 skips >= 2 opponents -> hearts unlocked!
  assertDeepEqual(
    getSelectableNextCards(round, hand, [
      card("7", "spades"),
      card("7", "hearts"),
    ]).map(cardKey).sort(),
    [cardKey(card("A", "hearts")), cardKey(card("K", "hearts"))].sort(),
    "after 2 sevens vs 2 opponents, hearts cards unlock",
  );

  // Step 3: after [7S, 7H, AH], new segment has 1 skip (< 2) -> only AD allowed!
  assertDeepEqual(
    getSelectableNextCards(round, hand, [
      card("7", "spades"),
      card("7", "hearts"),
      card("A", "hearts"),
    ]).map(cardKey),
    [cardKey(card("A", "diamonds"))],
    "after 1st Ace of new segment, only another Ace is selectable",
  );

  // Step 4: after [7S, 7H, AH, AD], 2 skips >= 2 -> diamonds unlocked (9D)!
  assertDeepEqual(
    getSelectableNextCards(round, hand, [
      card("7", "spades"),
      card("7", "hearts"),
      card("A", "hearts"),
      card("A", "diamonds"),
    ]).map(cardKey),
    [cardKey(card("9", "diamonds"))],
    "after 2 Aces, diamonds card 9D unlocks",
  );

  // Committing full combo [7S, 7H, AH, AD, 9D] uses both extra turns and ends
  // on 9D -> left neighbor (seat 1) drew 4 cards AND now takes the next turn.
  const fullRes = applyTurn(
    session,
    0,
    {
      cards: [
        card("7", "spades"),
        card("7", "hearts"),
        card("A", "hearts"),
        card("A", "diamonds"),
        card("9", "diamonds"),
      ],
    },
    createSeededPrng(7),
  );
  assert(fullRes.ok, "full loop combo commits");
  if (!fullRes.ok) return;
  assertEqual(
    fullRes.value.session.match?.round.activeSeatIndex,
    1,
    "after finishing loop on 9D, turn passes to seat 1",
  );
  assertEqual(
    fullRes.value.session.match?.round.hands[1]?.length,
    5,
    "seat 1 received +4 penalty cards from the two 7s",
  );

  // Committing partial combo [7S, 7H, AH] skips 1 opponent (seat 1) -> seat 2 plays!
  const partialRes = applyTurn(
    session,
    0,
    {
      cards: [card("7", "spades"), card("7", "hearts"), card("A", "hearts")],
    },
    createSeededPrng(7),
  );
  assert(partialRes.ok, "partial loop combo commits");
  if (!partialRes.ok) return;
  assertEqual(
    partialRes.value.session.match?.round.activeSeatIndex,
    2,
    "trailing single Ace skips seat 1 so seat 2 plays next",
  );
});

Deno.test("cross-turn Bridge! across two consecutive applyTurn calls ends round immediately", () => {
  const session = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "9",
    consecutiveSameRankCount: 1,
    hands: {
      0: [card("Q", "spades"), card("Q", "hearts"), card("K", "clubs")],
      1: [card("Q", "diamonds"), card("Q", "clubs"), card("A", "spades")],
    },
    drawDeck: [card("6", "clubs")],
  });

  const turn1 = applyTurn(
    session,
    0,
    { cards: [card("Q", "spades"), card("Q", "hearts")] },
    createSeededPrng(11),
  );
  assert(turn1.ok, "turn 1 succeeds");
  if (!turn1.ok) return;
  assertEqual(
    turn1.value.session.match?.round.consecutiveSameRankCount,
    2,
    "consecutiveSameRankCount persisted as 2",
  );
  assertEqual(
    turn1.value.session.match?.round.activeSeatIndex,
    1,
    "seat 1 active after turn 1",
  );

  const turn2 = applyTurn(
    turn1.value.session,
    1,
    { cards: [card("Q", "diamonds"), card("Q", "clubs")] },
    createSeededPrng(12),
  );
  assert(turn2.ok, "turn 2 triggers cross-turn Bridge!");
  if (!turn2.ok) return;

  const roundEnd = turn2.value.events.find((e) => e.type === "round_ended");
  assert(roundEnd?.type === "round_ended", "round_ended event present");
  if (roundEnd?.type === "round_ended") {
    assertEqual(roundEnd.reason, "bridge", "reason is bridge");
    assertDeepEqual(
      roundEnd.updatedMatchScores,
      { 0: 10, 1: 15 },
      "both players' remaining hands tallied (K=10, A=15)",
    );
  }
  assertEqual(
    turn2.value.session.match?.round.roundNumber,
    1,
    "next round is not dealt before every seat continues",
  );
  assertEqual(
    turn2.value.session.match?.roundContinue?.nextRoundLeadSeat,
    1,
    "Bridge! actor leads the next round",
  );
});

Deno.test("Bridge! of four 6s or four 7s ends round immediately without cover or draw penalty", () => {
  const sixSession = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "9",
    hands: {
      0: [
        card("6", "spades"),
        card("6", "hearts"),
        card("6", "diamonds"),
        card("6", "clubs"),
        card("10", "spades"),
      ],
      1: [card("A", "hearts")],
    },
    drawDeck: [card("9", "hearts")],
  });
  const sixRes = applyTurn(
    sixSession,
    0,
    {
      cards: [
        card("6", "spades"),
        card("6", "hearts"),
        card("6", "diamonds"),
        card("6", "clubs"),
      ],
    },
    createSeededPrng(5),
  );
  assert(sixRes.ok, "four 6s Bridge! commits immediately");
  if (sixRes.ok) {
    const end = sixRes.value.events.find((e) => e.type === "round_ended");
    assert(end?.type === "round_ended" && end.reason === "bridge", "bridge");
  }

  const sevenSession = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "9",
    hands: {
      0: [
        card("7", "spades"),
        card("7", "hearts"),
        card("7", "diamonds"),
        card("7", "clubs"),
        card("9", "clubs"),
      ],
      1: [card("K", "hearts")],
    },
    drawDeck: [card("A", "spades"), card("A", "hearts")],
  });
  const sevenRes = applyTurn(
    sevenSession,
    0,
    {
      cards: [
        card("7", "spades"),
        card("7", "hearts"),
        card("7", "diamonds"),
        card("7", "clubs"),
      ],
    },
    createSeededPrng(6),
  );
  assert(sevenRes.ok, "four 7s Bridge! commits immediately");
  if (sevenRes.ok) {
    const end = sevenRes.value.events.find((e) => e.type === "round_ended");
    assert(
      end?.type === "round_ended" && end.updatedMatchScores[1] === 10,
      "no +8 draw penalty dealt after immediate Bridge! (seat 1 scored K=10 only)",
    );
  }
});

Deno.test("deck reshuffle & total deck exhaustion stalemate terminate cleanly with zero loops", () => {
  // Standard reshuffle keeps top discard card and shuffles buried cards.
  const reshuffled = drawCardsWithReshuffle(
    [],
    [
      card("9", "spades"),
      card("10", "hearts"),
      card("K", "diamonds"),
      card("Q", "clubs"),
    ],
    2,
    createSeededPrng(33),
  );
  assertEqual(reshuffled.exhausted, false, "not exhausted after reshuffle");
  assertEqual(reshuffled.drawn.length, 2, "drew 2 cards");
  assertEqual(reshuffled.drawDeck.length, 1, "1 recycled card remains in deck");
  assertDeepEqual(
    reshuffled.discardPile,
    [card("Q", "clubs")],
    "top discard card preserved",
  );
  assertDeepEqual(reshuffled.reshuffledDeckSizes, [3], "reshuffled 3 cards");

  // Total exhaustion during voluntary draw ends round immediately.
  const emptyDeckSession = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "clubs",
    topRank: "Q",
    hands: {
      0: [card("K", "spades")],
      1: [card("J", "hearts")],
    },
    drawDeck: [],
    discardPile: [card("Q", "clubs")],
  });
  const drawEnd = applyDrawCard(emptyDeckSession, 0, createSeededPrng(44));
  assert(drawEnd.ok, "exhausted draw resolves cleanly");
  if (!drawEnd.ok) return;
  const endEvent = drawEnd.value.events.find((e) => e.type === "round_ended");
  assert(endEvent?.type === "round_ended", "round_ended emitted");
  if (endEvent?.type === "round_ended") {
    assertEqual(endEvent.reason, "deck_exhausted", "reason is deck_exhausted");
    assertDeepEqual(
      endEvent.updatedMatchScores,
      { 0: 10, 1: 20 },
      "scores tallied on stalemate",
    );
  }

  // Total exhaustion during 7 penalty draw ends round cleanly.
  const penaltyExhaustSession = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "diamonds",
    topRank: "7",
    hands: {
      0: [card("7", "spades"), card("K", "clubs")],
      1: [card("10", "hearts")],
    },
    drawDeck: [],
    discardPile: [card("7", "diamonds")],
  });
  const penRes = applyTurn(
    penaltyExhaustSession,
    0,
    { cards: [card("7", "spades")] },
    createSeededPrng(55),
  );
  assert(penRes.ok, "penalty exhaustion resolves cleanly");
  if (!penRes.ok) return;
  const penEnd = penRes.value.events.find((e) => e.type === "round_ended");
  assert(
    penEnd?.type === "round_ended" && penEnd.reason === "deck_exhausted",
    "penalty draw exhaustion ends round with deck_exhausted",
  );
});

Deno.test("voluntary draw & pass turn guards enforce 1-draw limit and uncovered-6 lock", () => {
  const session = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "10",
    hands: {
      0: [card("9", "hearts")],
      1: [card("9", "clubs")],
    },
    drawDeck: [card("8", "diamonds"), card("8", "clubs")],
  });

  // Cannot pass before drawing.
  const passBeforeDraw = applyPassTurn(session, 0);
  assert(
    !passBeforeDraw.ok && passBeforeDraw.code === "MUST_DRAW_BEFORE_PASS",
    "pass before draw rejected",
  );

  // First draw succeeds.
  const draw1 = applyDrawCard(session, 0, createSeededPrng(1));
  assert(draw1.ok, "1st voluntary draw succeeds");
  if (!draw1.ok) return;
  assertEqual(
    draw1.value.session.match?.round.hasDrawnThisTurn,
    true,
    "hasDrawnThisTurn set to true",
  );

  // Second draw rejected.
  const draw2 = applyDrawCard(draw1.value.session, 0, createSeededPrng(1));
  assert(
    !draw2.ok && draw2.code === "ALREADY_DRAWN",
    "2nd voluntary draw rejected",
  );

  // Pass turn succeeds after drawing.
  const passAfterDraw = applyPassTurn(draw1.value.session, 0);
  assert(passAfterDraw.ok, "pass after draw succeeds");
  if (!passAfterDraw.ok) return;
  assertEqual(
    passAfterDraw.value.session.match?.round.activeSeatIndex,
    1,
    "turn passes to seat 1",
  );
  assertEqual(
    passAfterDraw.value.session.match?.round.hasDrawnThisTurn,
    false,
    "hasDrawnThisTurn resets for next player",
  );

  // Uncovered 6 pending forbids passing and permits repeated draws.
  const pendingSix = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "6",
    hands: { 0: [card("9", "hearts")], 1: [card("9", "clubs")] },
    drawDeck: [card("8", "diamonds"), card("8", "clubs")],
    hasDrawnThisTurn: true,
    uncoveredSixPending: true,
  });
  const passSix = applyPassTurn(pendingSix, 0);
  assert(
    !passSix.ok && passSix.code === "CANNOT_PASS_WITH_UNCOVERED_SIX",
    "cannot pass with uncovered 6",
  );
  const drawSix = applyDrawCard(pendingSix, 0, createSeededPrng(2));
  assert(drawSix.ok, "can draw again while uncoveredSixPending is true");
});

Deno.test("endless table session preserves tableLosses across startNextMatch & anti-cheat view hides opponent hands", () => {
  const created = createTableSession({
    tableId: "tbl-1",
    hostUserId: "uid-0",
    seats: makeSeats(3),
  });
  assert(created.ok, "createTableSession succeeds");
  if (!created.ok) return;

  const started = startFirstMatch(created.value, 777);
  assert(started.ok, "startFirstMatch succeeds");
  if (!started.ok) return;

  // Verify anti-cheat view hides opponent hands and drawDeck order.
  const viewSeat1 = sanitizeViewForPlayer(started.value, 1);
  assert(viewSeat1.ok, "sanitizeViewForPlayer succeeds for seat 1");
  if (!viewSeat1.ok) return;
  assertEqual(viewSeat1.value.hand.length, 5, "viewer sees own 5 cards");
  assertDeepEqual(
    viewSeat1.value.players.map((p) => p.cardCount),
    [5, 5, 5],
    "viewer sees card counts only",
  );
  assertEqual(viewSeat1.value.drawDeckCount, 20, "drawDeckCount exposed");
  assert(!("drawDeck" in viewSeat1.value), "raw drawDeck not exposed");
  assert(!("hands" in viewSeat1.value), "raw hands map not exposed");

  const invalidViewer = sanitizeViewForPlayer(started.value, 99);
  assert(
    !invalidViewer.ok && invalidViewer.code === "INVALID_SEAT",
    "invalid viewer rejected",
  );

  // Simulate match end (> +125) and then Play Again (startNextMatch).
  const nearEnd = makeCustomSession({
    seatCount: 3,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "9",
    hands: {
      0: [card("J", "spades")],
      1: [card("A", "hearts")],
      2: [card("9", "clubs")],
    },
    drawDeck: [card("6", "clubs")],
    matchScores: { 0: 20, 1: 115, 2: 50 },
    tableLosses: { 0: 2, 1: 4, 2: 1 },
  });

  const endRes = applyTurn(
    nearEnd,
    0,
    { cards: [card("J", "spades")], declaredSuit: "hearts" },
    createSeededPrng(888),
  );
  assert(endRes.ok, "finishing move ends match");
  if (!endRes.ok) return;

  const finishedSession = endRes.value.session;
  assertEqual(
    finishedSession.status,
    "match_finished",
    "status match_finished",
  );
  assertEqual(finishedSession.match?.status, "finished", "match finished");
  assertDeepEqual(
    finishedSession.match?.matchScores,
    { 0: 0, 1: 130, 2: 50 },
    "seat 0 got -20 Jack bonus (20 -> 0); seat 1 hit 130",
  );
  assertDeepEqual(
    finishedSession.tableLosses,
    { 0: 2, 1: 5, 2: 1 },
    "seat 1 incremented tableLosses 4 -> 5",
  );

  const nextMatch = startNextMatch(finishedSession, 999);
  assert(nextMatch.ok, "startNextMatch succeeds");
  if (!nextMatch.ok) return;
  assertEqual(nextMatch.value.status, "playing", "back to playing");
  assertEqual(nextMatch.value.match?.matchNumber, 2, "matchNumber incremented");
  assertDeepEqual(
    nextMatch.value.match?.matchScores,
    { 0: 0, 1: 0, 2: 0 },
    "matchScores reset to 0",
  );
  assertDeepEqual(
    nextMatch.value.tableLosses,
    { 0: 2, 1: 5, 2: 1 },
    "tableLosses preserved across matches",
  );
  assertEqual(
    nextMatch.value.match?.round.activeSeatIndex,
    0,
    "match winner seat 0 leads Match 2 Round 1",
  );
});

Deno.test("card penalty helpers & error guards cover all boundary cases", () => {
  assertEqual(getCardPenalty("6"), 0, "6 = 0");
  assertEqual(getCardPenalty("7"), 0, "7 = 0");
  assertEqual(getCardPenalty("8"), 0, "8 = 0");
  assertEqual(getCardPenalty("9"), 0, "9 = 0");
  assertEqual(getCardPenalty("10"), 10, "10 = 10");
  assertEqual(getCardPenalty("Q"), 10, "Q = 10");
  assertEqual(getCardPenalty("K"), 10, "K = 10");
  assertEqual(getCardPenalty("A"), 15, "A = 15");
  assertEqual(getCardPenalty("J"), 20, "J = 20");
  assertEqual(
    calculateHandPenalty([card("J", "spades"), card("A", "hearts")]),
    35,
    "J + A = 35",
  );

  const badTable = createTableSession({
    tableId: "t",
    hostUserId: "u",
    seats: makeSeats(1),
  });
  assert(
    !badTable.ok && badTable.code === "INVALID_PLAYER_COUNT",
    "1 player rejected",
  );

  const badTable5 = createTableSession({
    tableId: "t",
    hostUserId: "u",
    seats: makeSeats(5),
  });
  assert(
    !badTable5.ok && badTable5.code === "INVALID_PLAYER_COUNT",
    "5 players rejected",
  );

  const session = makeCustomSession({
    seatCount: 2,
    activeSeatIndex: 0,
    activeSuit: "spades",
    topRank: "9",
    hands: {
      0: [card("9", "hearts")],
      1: [card("9", "clubs")],
    },
    drawDeck: [card("6", "clubs")],
  });

  const wrongTurn = applyTurn(
    session,
    1,
    { cards: [card("9", "clubs")] },
    createSeededPrng(1),
  );
  assert(
    !wrongTurn.ok && wrongTurn.code === "NOT_ACTIVE_PLAYER",
    "out-of-turn actor rejected",
  );

  const emptyTurn = applyTurn(session, 0, { cards: [] }, createSeededPrng(1));
  assert(
    !emptyTurn.ok && emptyTurn.code === "EMPTY_TURN",
    "empty turn rejected",
  );

  const dupTurn = applyTurn(
    session,
    0,
    { cards: [card("9", "hearts"), card("9", "hearts")] },
    createSeededPrng(1),
  );
  assert(
    !dupTurn.ok && dupTurn.code === "DUPLICATE_CARD_IN_TURN",
    "duplicate card rejected",
  );

  const notInHand = applyTurn(
    session,
    0,
    { cards: [card("9", "diamonds")] },
    createSeededPrng(1),
  );
  assert(
    !notInHand.ok && notInHand.code === "CARD_NOT_IN_HAND",
    "missing card rejected",
  );

  const unexpectedSuit = applyTurn(
    session,
    0,
    { cards: [card("9", "hearts")], declaredSuit: "spades" },
    createSeededPrng(1),
  );
  assert(
    !unexpectedSuit.ok && unexpectedSuit.code === "UNEXPECTED_DECLARED_SUIT",
    "unexpected declaredSuit rejected",
  );
});
