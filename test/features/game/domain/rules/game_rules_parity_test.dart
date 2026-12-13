import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

PlayingCard _card(CardRank rank, CardSuit suit) =>
    PlayingCard(suit: suit, rank: rank);

List<PlayerSeat> _makeSeats(int count) => [
  for (var i = 0; i < count; i += 1)
    PlayerSeat(
      seatIndex: i,
      userId: 'uid-$i',
      displayName: 'Guest_${1000 + i}',
    ),
];

Map<String, Object?> _asMap(Object? value) =>
    (value! as Map<Object?, Object?>).cast<String, Object?>();

List<Object?> _asList(Object? value) => value! as List<Object?>;

PlayingCard _parseCard(Object? raw) {
  final map = _asMap(raw);
  return PlayingCard(
    suit: CardSuit.fromWire(map['suit']! as String),
    rank: CardRank.fromWire(map['rank']! as String),
  );
}

List<PlayingCard> _parseCards(Object? raw) => [
  for (final item in _asList(raw)) _parseCard(item),
];

Map<int, int> _parseIntMap(Object? raw) {
  final map = _asMap(raw);
  return {
    for (final entry in map.entries)
      int.parse(entry.key): (entry.value! as num).toInt(),
  };
}

Map<int, List<PlayingCard>> _parseHands(Object? raw) {
  final map = _asMap(raw);
  return {
    for (final entry in map.entries)
      int.parse(entry.key): _parseCards(entry.value),
  };
}

List<int> _parseIntList(Object? raw) => [
  for (final item in _asList(raw)) (item! as num).toInt(),
];

TableSessionState _makeCustomSession({
  required int seatCount,
  required int activeSeatIndex,
  required CardSuit activeSuit,
  required CardRank topRank,
  required Map<int, List<PlayingCard>> hands,
  required List<PlayingCard> drawDeck,
  int consecutiveSameRankCount = 1,
  List<PlayingCard>? discardPile,
  Map<int, int>? matchScores,
  Map<int, int>? tableLosses,
  bool hasDrawnThisTurn = false,
  bool uncoveredSixPending = false,
}) {
  final seats = _makeSeats(seatCount);
  final zeroScores = {for (final seat in seats) seat.seatIndex: 0};

  return TableSessionState(
    tableId: 'table-test',
    hostUserId: 'uid-0',
    status: TableSessionStatus.playing,
    seats: seats,
    tableLosses: tableLosses ?? zeroScores,
    match: MatchState(
      matchNumber: 1,
      status: MatchStatus.inProgress,
      matchScores: matchScores ?? zeroScores,
      winnerSeatIndex: null,
      loserSeatIndices: const <int>[],
      round: RoundState(
        roundNumber: 1,
        drawDeck: drawDeck,
        discardPile:
            discardPile ?? [PlayingCard(suit: activeSuit, rank: topRank)],
        activeSuit: activeSuit,
        topRank: topRank,
        consecutiveSameRankCount: consecutiveSameRankCount,
        hands: hands,
        activeSeatIndex: activeSeatIndex,
        hasDrawnThisTurn: hasDrawnThisTurn,
        uncoveredSixPending: uncoveredSixPending,
        lastActorSeatIndex: null,
      ),
    ),
  );
}

Map<String, Object?> _loadTestVectors() {
  final file = File('supabase/functions/_shared/game_rules/test_vectors.json');
  if (!file.existsSync()) {
    throw StateError('Shared test_vectors.json not found at ${file.path}');
  }
  return _asMap(jsonDecode(file.readAsStringSync()));
}

void main() {
  final vectors = _loadTestVectors();

  group('Shared JSON test_vectors.json parity', () {
    test('deckAndDeal vectors match TypeScript deterministically', () {
      final deckAndDeal = _asMap(vectors['deckAndDeal']);
      final deck = createStandard36Deck();

      expect(deck.length, (deckAndDeal['expectedDeckSize']! as num).toInt());
      expect(deck.map(cardKey).toSet().length, 36);

      final expectedCardsPerHand = (deckAndDeal['expectedCardsPerHand']! as num)
          .toInt();

      for (final rawDeal in _asList(deckAndDeal['deals'])) {
        final vector = _asMap(rawDeal);
        final name = vector['name']! as String;
        final seatCount = (vector['seatCount']! as num).toInt();
        final seed = (vector['seed']! as num).toInt();
        final startingSeatIndex = (vector['startingSeatIndex']! as num).toInt();
        final seats = _makeSeats(seatCount);

        final dealA = dealInitialRound(
          seats: seats,
          roundNumber: 1,
          startingSeatIndex: startingSeatIndex,
          seed: seed,
        );
        final dealB = dealInitialRound(
          seats: seats,
          roundNumber: 1,
          startingSeatIndex: startingSeatIndex,
          seed: seed,
        );

        expect(dealA, isA<RuleOk<RoundState>>(), reason: '$name dealA ok');
        expect(dealB, isA<RuleOk<RoundState>>(), reason: '$name dealB ok');

        final roundA = (dealA as RuleOk<RoundState>).value;
        final roundB = (dealB as RuleOk<RoundState>).value;

        expect(roundA, equals(roundB), reason: '$name deterministic');
        expect(
          roundA.drawDeck.length,
          (vector['expectedDrawDeckCount']! as num).toInt(),
          reason: '$name drawDeckCount',
        );
        expect(
          roundA.discardPile.length,
          (vector['expectedDiscardCount']! as num).toInt(),
          reason: '$name discardCount',
        );
        expect(roundA.consecutiveSameRankCount, 1, reason: '$name consecutive');
        expect(roundA.uncoveredSixPending, isFalse, reason: '$name opening 6');
        for (final seat in seats) {
          expect(
            roundA.hands[seat.seatIndex]?.length,
            expectedCardsPerHand,
            reason: '$name hand size seat ${seat.seatIndex}',
          );
        }
      }
    });

    test(
      'Mulberry32 PRNG and dealt card order match TypeScript bit-for-bit',
      () {
        final rng = createSeededPrng(1001);
        final samples = [for (var i = 0; i < 5; i += 1) rng()];
        expect(samples, [
          0.14117497857660055,
          0.26740360795520246,
          0.11109626526013017,
          0.33289436250925064,
          0.6569510197732598,
        ]);

        final deal1001 = (dealInitialRound(
          seats: _makeSeats(2),
          roundNumber: 1,
          startingSeatIndex: 0,
          seed: 1001,
        ) as RuleOk<RoundState>).value;
        expect(deal1001.discardPile.single.cardKey, '6:spades');
        expect(deal1001.hands[0]!.map(cardKey).toList(), [
          'J:clubs',
          '7:clubs',
          '7:spades',
          'A:clubs',
          '7:diamonds',
        ]);

        final deal2002 = (dealInitialRound(
          seats: _makeSeats(3),
          roundNumber: 1,
          startingSeatIndex: 1,
          seed: 2002,
        ) as RuleOk<RoundState>).value;
        expect(deal2002.discardPile.single.cardKey, 'A:hearts');
        expect(deal2002.hands[0]!.map(cardKey).toList(), [
          '6:diamonds',
          'Q:hearts',
          'K:hearts',
          '10:clubs',
          'A:spades',
        ]);

        final deal3003 = (dealInitialRound(
          seats: _makeSeats(4),
          roundNumber: 1,
          startingSeatIndex: 2,
          seed: 3003,
        ) as RuleOk<RoundState>).value;
        expect(deal3003.discardPile.single.cardKey, '8:spades');
        expect(deal3003.hands[0]!.map(cardKey).toList(), [
          'A:diamonds',
          'J:hearts',
          'Q:spades',
          'Q:clubs',
          '10:hearts',
        ]);
      },
    );

    test('sequenceValidation vectors match TypeScript', () {
      for (final rawVector in _asList(vectors['sequenceValidation'])) {
        final vector = _asMap(rawVector);
        final name = vector['name']! as String;
        final seatCount = (vector['seatCount']! as num).toInt();
        final activeSuit = CardSuit.fromWire(vector['activeSuit']! as String);
        final topRank = CardRank.fromWire(vector['topRank']! as String);
        final consecutiveCount = (vector['consecutiveSameRankCount']! as num)
            .toInt();
        final hand = _parseCards(vector['hand']);
        final draftCards = _parseCards(vector['draftCards']);
        final rawDeclared = vector['declaredSuit'] as String?;
        final declaredSuit = rawDeclared != null
            ? CardSuit.fromWire(rawDeclared)
            : null;

        final hands = <int, List<PlayingCard>>{0: hand};
        for (var i = 1; i < seatCount; i += 1) {
          hands[i] = [_card(CardRank.nine, CardSuit.clubs)];
        }

        final round = RoundState(
          roundNumber: 1,
          drawDeck: const <PlayingCard>[],
          discardPile: [PlayingCard(suit: activeSuit, rank: topRank)],
          activeSuit: activeSuit,
          topRank: topRank,
          consecutiveSameRankCount: consecutiveCount,
          hands: hands,
          activeSeatIndex: 0,
          hasDrawnThisTurn: false,
          uncoveredSixPending: false,
          lastActorSeatIndex: null,
        );

        final expectedCanCommit = vector['expectedCanCommit']! as bool;
        expect(
          canCommitTurn(
            round,
            seatCount,
            hand,
            draftCards,
            declaredSuit: declaredSuit,
          ),
          expectedCanCommit,
          reason: '$name canCommitTurn',
        );
        expect(
          canCommitTurnForView(
            seatCount: seatCount,
            activeSuit: activeSuit,
            topRank: topRank,
            consecutiveSameRankCount: consecutiveCount,
            hand: hand,
            draftCards: draftCards,
            declaredSuit: declaredSuit,
          ),
          expectedCanCommit,
          reason: '$name canCommitTurnForView',
        );

        final expectedErrorCode = vector['expectedErrorCode'] as String?;
        if (expectedErrorCode != null) {
          final validation = validateTurnSequence(
            round,
            seatCount,
            hand,
            draftCards,
            declaredSuit: declaredSuit,
          );
          expect(
            validation,
            isA<RuleErr<ValidatedTurnSequence>>(),
            reason: name,
          );
          expect(
            (validation as RuleErr<ValidatedTurnSequence>).code,
            RuleErrorCode.fromWire(expectedErrorCode),
            reason: '$name errorCode',
          );
        }

        if (vector.containsKey('expectedSelectableAfterDraft')) {
          final expectedKeys = _parseCards(
            vector['expectedSelectableAfterDraft'],
          ).map(cardKey).toList()..sort();
          final selectableFromRound = getSelectableNextCards(
            round,
            hand,
            draftCards,
          ).map(cardKey).toList()..sort();
          final selectableFromView = getSelectableNextCardsForView(
            seatCount: seatCount,
            activeSuit: activeSuit,
            topRank: topRank,
            consecutiveSameRankCount: consecutiveCount,
            hand: hand,
            draftCards: draftCards,
          ).map(cardKey).toList()..sort();

          expect(selectableFromRound, expectedKeys, reason: '$name selectable');
          expect(
            selectableFromView,
            expectedKeys,
            reason: '$name view selectable',
          );
        }
      }
    });

    test('turnResolution vectors match TypeScript', () {
      for (final rawVector in _asList(vectors['turnResolution'])) {
        final vector = _asMap(rawVector);
        final name = vector['name']! as String;
        final seatCount = (vector['seatCount']! as num).toInt();
        final activeSeatIndex = (vector['activeSeatIndex']! as num).toInt();
        final activeSuit = CardSuit.fromWire(vector['activeSuit']! as String);
        final topRank = CardRank.fromWire(vector['topRank']! as String);
        final consecutiveCount = (vector['consecutiveSameRankCount']! as num)
            .toInt();

        final session = _makeCustomSession(
          seatCount: seatCount,
          activeSeatIndex: activeSeatIndex,
          activeSuit: activeSuit,
          topRank: topRank,
          consecutiveSameRankCount: consecutiveCount,
          hands: _parseHands(vector['hands']),
          drawDeck: _parseCards(vector['drawDeck']),
        );

        final commandMap = _asMap(vector['command']);
        final rawDeclared = commandMap['declaredSuit'] as String?;
        final command = PlayTurnCommand(
          cards: _parseCards(commandMap['cards']),
          declaredSuit: rawDeclared != null
              ? CardSuit.fromWire(rawDeclared)
              : null,
        );

        final result = applyTurn(
          session,
          activeSeatIndex,
          command,
          createSeededPrng(42),
        );
        expect(result, isA<RuleOk<TurnResolution>>(), reason: '$name ok');
        final resolution = (result as RuleOk<TurnResolution>).value;
        final nextMatch = resolution.session.match!;
        final expectedRoundEnded = vector['expectedRoundEnded']! as bool;
        final roundEndedEvents = resolution.events
            .whereType<RoundEndedEvent>()
            .toList();

        expect(
          roundEndedEvents.isNotEmpty,
          expectedRoundEnded,
          reason: '$name roundEnded',
        );

        if (expectedRoundEnded) {
          final roundEnded = roundEndedEvents.single;
          expect(
            roundEnded.reason,
            RoundEndReason.fromWire(
              vector['expectedRoundEndReason']! as String,
            ),
            reason: '$name roundEndReason',
          );
          expect(
            roundEnded.updatedMatchScores,
            _parseIntMap(vector['expectedUpdatedMatchScores']),
            reason: '$name updatedMatchScores',
          );
          final rawLastMove = vector['expectedFinisherLastMove'];
          expect(
            roundEnded.finisherLastMove,
            rawLastMove == null ? isNull : _parseCards(rawLastMove),
            reason: '$name finisherLastMove',
          );
          expect(
            roundEnded.finalHands,
            nextMatch.round.hands,
            reason: '$name finalHands',
          );
          expect(nextMatch.round.roundNumber, 1, reason: '$name gate holds');
          expect(nextMatch.roundContinue, isNotNull, reason: '$name gate');

          // The next round is dealt only after every seat confirms Continue.
          var gated = resolution.session;
          for (final seat in gated.seats) {
            final confirmed = confirmRoundContinue(
              gated,
              seat.seatIndex,
              createSeededPrng(7),
            );
            expect(confirmed, isA<RuleOk<TurnResolution>>());
            gated = (confirmed as RuleOk<TurnResolution>).value.session;
          }
          expect(
            gated.match!.round.activeSeatIndex,
            (vector['expectedNextRoundLeadSeat']! as num).toInt(),
            reason: '$name nextRoundLeadSeat',
          );
          expect(gated.match!.round.roundNumber, 2, reason: '$name round 2');
        } else {
          expect(
            nextMatch.round.activeSeatIndex,
            (vector['expectedNextActiveSeatIndex']! as num).toInt(),
            reason: '$name nextActiveSeatIndex',
          );
          final actualCounts = {
            for (final entry in nextMatch.round.hands.entries)
              entry.key: entry.value.length,
          };
          expect(
            actualCounts,
            _parseIntMap(vector['expectedHandCounts']),
            reason: '$name handCounts',
          );
        }
      }
    });

    test('scoring vectors match TypeScript', () {
      for (final rawVector in _asList(vectors['scoring'])) {
        final vector = _asMap(rawVector);
        final name = vector['name']! as String;
        final finishedBy = (vector['finishedBySeatIndex'] as num?)?.toInt();

        final result = scoreRound(
          matchScores: _parseIntMap(vector['matchScores']),
          hands: _parseHands(vector['hands']),
          finishedBySeatIndex: finishedBy,
          trailingJackCount: (vector['trailingJackCount']! as num).toInt(),
        );

        expect(
          result.updatedMatchScores,
          _parseIntMap(vector['expectedUpdatedMatchScores']),
          reason: '$name updatedMatchScores',
        );
        expect(
          result.resetToZeroSeatIndices,
          _parseIntList(vector['expectedResetSeats']),
          reason: '$name resetSeats',
        );
        expect(
          result.matchEnded,
          vector['expectedMatchEnded']! as bool,
          reason: '$name matchEnded',
        );

        final expectedReason = vector['expectedMatchEndReason'] as String?;
        if (expectedReason != null) {
          expect(
            result.matchEndReason,
            MatchEndReason.fromWire(expectedReason),
            reason: '$name matchEndReason',
          );
        }
        if (vector.containsKey('expectedWinnerSeatIndex')) {
          expect(
            result.winnerSeatIndex,
            (vector['expectedWinnerSeatIndex'] as num?)?.toInt(),
            reason: '$name winnerSeatIndex',
          );
        }
        if (vector.containsKey('expectedLoserSeatIndices')) {
          expect(
            result.loserSeatIndices,
            _parseIntList(vector['expectedLoserSeatIndices']),
            reason: '$name loserSeatIndices',
          );
        }
      }
    });
  });

  group('Draw, pass, reshuffle & deck exhaustion rules', () {
    test('applyDrawCard allows one voluntary draw and blocks second draw', () {
      final session = _makeCustomSession(
        seatCount: 2,
        activeSeatIndex: 0,
        activeSuit: CardSuit.spades,
        topRank: CardRank.ten,
        hands: {
          0: [_card(CardRank.nine, CardSuit.hearts)],
          1: [_card(CardRank.king, CardSuit.clubs)],
        },
        drawDeck: [
          _card(CardRank.eight, CardSuit.diamonds),
          _card(CardRank.queen, CardSuit.clubs),
        ],
      );

      final firstDraw = applyDrawCard(session, 0, createSeededPrng(7));
      expect(firstDraw, isA<RuleOk<TurnResolution>>());
      final afterFirst = (firstDraw as RuleOk<TurnResolution>).value;
      expect(afterFirst.session.match!.round.hands[0]!.length, 2);
      expect(afterFirst.session.match!.round.hasDrawnThisTurn, isTrue);
      expect(afterFirst.events, [
        const CardDrawnEvent(seatIndex: 0, count: 1, voluntary: true),
      ]);

      final secondDraw = applyDrawCard(
        afterFirst.session,
        0,
        createSeededPrng(7),
      );
      expect(secondDraw, isA<RuleErr<TurnResolution>>());
      expect(
        (secondDraw as RuleErr<TurnResolution>).code,
        RuleErrorCode.alreadyDrawn,
      );
    });

    test('applyPassTurn requires prior draw and advances clockwise', () {
      final session = _makeCustomSession(
        seatCount: 3,
        activeSeatIndex: 1,
        activeSuit: CardSuit.spades,
        topRank: CardRank.ten,
        hands: {
          0: [_card(CardRank.nine, CardSuit.hearts)],
          1: [_card(CardRank.nine, CardSuit.clubs)],
          2: [_card(CardRank.king, CardSuit.diamonds)],
        },
        drawDeck: [_card(CardRank.eight, CardSuit.hearts)],
      );

      final prematurePass = applyPassTurn(session, 1);
      expect(prematurePass, isA<RuleErr<TurnResolution>>());
      expect(
        (prematurePass as RuleErr<TurnResolution>).code,
        RuleErrorCode.mustDrawBeforePass,
      );

      final drawn = (applyDrawCard(
        session,
        1,
        createSeededPrng(9),
      ) as RuleOk<TurnResolution>).value;
      final passed = applyPassTurn(drawn.session, 1);
      expect(passed, isA<RuleOk<TurnResolution>>());
      final res = (passed as RuleOk<TurnResolution>).value;
      expect(res.session.match!.round.activeSeatIndex, 2);
      expect(res.session.match!.round.hasDrawnThisTurn, isFalse);
      expect(res.session.match!.round.lastActorSeatIndex, 1);
      expect(res.events, [
        const TurnPassedEvent(seatIndex: 1, nextSeatIndex: 2),
      ]);
    });

    test('applyDrawCard reshuffles buried discard pile keeping top card', () {
      final topCard = _card(CardRank.ten, CardSuit.spades);
      final session = _makeCustomSession(
        seatCount: 2,
        activeSeatIndex: 0,
        activeSuit: CardSuit.spades,
        topRank: CardRank.ten,
        hands: {
          0: [_card(CardRank.nine, CardSuit.hearts)],
          1: [_card(CardRank.king, CardSuit.clubs)],
        },
        drawDeck: const <PlayingCard>[],
        discardPile: [
          _card(CardRank.eight, CardSuit.hearts),
          _card(CardRank.nine, CardSuit.diamonds),
          topCard,
        ],
      );

      final res = (applyDrawCard(
        session,
        0,
        createSeededPrng(11),
      ) as RuleOk<TurnResolution>).value;
      expect(res.session.match!.round.discardPile, [topCard]);
      expect(res.session.match!.round.drawDeck.length, 1);
      expect(res.session.match!.round.hands[0]!.length, 2);
      expect(res.events, [
        const DeckReshuffledEvent(newDrawDeckCount: 2),
        const CardDrawnEvent(seatIndex: 0, count: 1, voluntary: true),
      ]);
    });

    test(
      'applyDrawCard terminates round immediately on total deck exhaustion',
      () {
        final session = _makeCustomSession(
          seatCount: 2,
          activeSeatIndex: 0,
          activeSuit: CardSuit.spades,
          topRank: CardRank.ten,
          hands: {
            0: [_card(CardRank.king, CardSuit.hearts)],
            1: [_card(CardRank.ace, CardSuit.clubs)],
          },
          drawDeck: const <PlayingCard>[],
          discardPile: [_card(CardRank.ten, CardSuit.spades)],
        );

        final res = (applyDrawCard(
          session,
          0,
          createSeededPrng(13),
        ) as RuleOk<TurnResolution>).value;
        final roundEnded = res.events.whereType<RoundEndedEvent>().single;
        expect(roundEnded.reason, RoundEndReason.deckExhausted);
        expect(roundEnded.finisherSeatIndex, isNull);
        expect(roundEnded.updatedMatchScores, {0: 10, 1: 15});
        expect(roundEnded.finisherLastMove, isNull);
        // Next round waits for Continue; the drawing actor leads it.
        expect(res.session.match!.round.roundNumber, 1);
        expect(res.session.match!.roundContinue?.nextRoundLeadSeat, 0);
      },
    );

    test('uncoveredSixPending allows multiple draws, blocks pass, and clears on cover', () {
      final session = _makeCustomSession(
        seatCount: 2,
        activeSeatIndex: 0,
        activeSuit: CardSuit.hearts,
        topRank: CardRank.six,
        uncoveredSixPending: true,
        hands: {
          0: [_card(CardRank.king, CardSuit.clubs)],
          1: [_card(CardRank.nine, CardSuit.diamonds)],
        },
        drawDeck: [
          _card(CardRank.ten, CardSuit.spades),
          _card(CardRank.nine, CardSuit.hearts),
        ],
      );

      final passAttempt = applyPassTurn(session, 0);
      expect(
        (passAttempt as RuleErr<TurnResolution>).code,
        RuleErrorCode.cannotPassWithUncoveredSix,
      );

      final draw1 = (applyDrawCard(
        session,
        0,
        createSeededPrng(1),
      ) as RuleOk<TurnResolution>).value;
      expect(draw1.events, [
        const CardDrawnEvent(seatIndex: 0, count: 1, voluntary: false),
      ]);

      // Second draw is allowed while uncoveredSixPending is true.
      final draw2 = (applyDrawCard(
        draw1.session,
        0,
        createSeededPrng(1),
      ) as RuleOk<TurnResolution>).value;
      expect(draw2.session.match!.round.hands[0]!.length, 3);

      // View helper confirms only the drawn heart covers the pending 6 of hearts.
      final selectable = getSelectableNextCardsForView(
        seatCount: 2,
        activeSuit: CardSuit.hearts,
        topRank: CardRank.six,
        consecutiveSameRankCount: 1,
        uncoveredSixPending: true,
        hand: draw2.session.match!.round.hands[0]!,
        draftCards: const <PlayingCard>[],
      );
      expect(selectable, [_card(CardRank.nine, CardSuit.hearts)]);

      // Covering the 6 clears uncoveredSixPending and passes turn to seat 1.
      final covered = (applyTurn(
        draw2.session,
        0,
        PlayTurnCommand(cards: [_card(CardRank.nine, CardSuit.hearts)]),
        createSeededPrng(1),
      ) as RuleOk<TurnResolution>).value;
      expect(covered.session.match!.round.uncoveredSixPending, isFalse);
      expect(covered.session.match!.round.activeSeatIndex, 1);
    });
  });

  group('Scoring milestones, session lifecycle & view helpers', () {
    test('cardPoints and handPoints match canonical Street Bridge values', () {
      expect(cardPoints(CardRank.six), 0);
      expect(cardPoints(CardRank.seven), 0);
      expect(cardPoints(CardRank.eight), 0);
      expect(cardPoints(CardRank.nine), 0);
      expect(cardPoints(CardRank.ten), 10);
      expect(cardPoints(CardRank.queen), 10);
      expect(cardPoints(CardRank.king), 10);
      expect(cardPoints(CardRank.ace), 15);
      expect(cardPoints(CardRank.jack), 20);
      expect(
        handPoints([
          _card(CardRank.six, CardSuit.spades),
          _card(CardRank.ten, CardSuit.hearts),
          _card(CardRank.ace, CardSuit.diamonds),
          _card(CardRank.jack, CardSuit.clubs),
        ]),
        45,
      );
    });

    test(
      'exact +125 resets to 0 end-to-end via applyTurn and continues match',
      () {
        final session = _makeCustomSession(
          seatCount: 2,
          activeSeatIndex: 0,
          activeSuit: CardSuit.spades,
          topRank: CardRank.ten,
          matchScores: {0: 30, 1: 105},
          hands: {
            0: [_card(CardRank.nine, CardSuit.spades)],
            1: [_card(CardRank.jack, CardSuit.hearts)],
          },
          drawDeck: [_card(CardRank.eight, CardSuit.clubs)],
        );

        final res = (applyTurn(
          session,
          0,
          PlayTurnCommand(cards: [_card(CardRank.nine, CardSuit.spades)]),
          createSeededPrng(99),
        ) as RuleOk<TurnResolution>).value;

        final roundEnded = res.events.whereType<RoundEndedEvent>().single;
        expect(roundEnded.resetToZeroSeatIndices, [1]);
        expect(roundEnded.updatedMatchScores, {0: 30, 1: 0});
        expect(res.session.status, TableSessionStatus.playing);
        expect(res.session.match!.roundContinue, isNotNull);
      },
    );

    test('finishing under -125 triggers instant win and startNextMatch preserves losses', () {
      final session = _makeCustomSession(
        seatCount: 3,
        activeSeatIndex: 0,
        activeSuit: CardSuit.spades,
        topRank: CardRank.ten,
        matchScores: {0: -110, 1: 20, 2: 35},
        tableLosses: {0: 1, 1: 0, 2: 2},
        hands: {
          0: [_card(CardRank.jack, CardSuit.clubs)],
          1: [_card(CardRank.nine, CardSuit.hearts)],
          2: [_card(CardRank.eight, CardSuit.diamonds)],
        },
        drawDeck: [_card(CardRank.seven, CardSuit.spades)],
      );

      final res = (applyTurn(
        session,
        0,
        PlayTurnCommand(
          cards: [_card(CardRank.jack, CardSuit.clubs)],
          declaredSuit: CardSuit.hearts,
        ),
        createSeededPrng(77),
      ) as RuleOk<TurnResolution>).value;

      expect(res.session.status, TableSessionStatus.matchFinished);
      expect(res.session.tableLosses, {0: 1, 1: 1, 2: 3});
      final matchEnded = res.events.whereType<MatchEndedEvent>().single;
      expect(matchEnded.reason, MatchEndReason.instantNegativeWin);
      expect(matchEnded.winnerSeatIndex, 0);
      expect(matchEnded.loserSeatIndices, [1, 2]);
      expect(matchEnded.finalMatchScores, {0: -130, 1: 20, 2: 35});

      final nextMatch = (startNextMatch(
        res.session,
        seed: 555,
      ) as RuleOk<TableSessionState>).value;
      expect(nextMatch.status, TableSessionStatus.playing);
      expect(nextMatch.match!.matchNumber, 2);
      expect(nextMatch.match!.matchScores, {0: 0, 1: 0, 2: 0});
      expect(nextMatch.tableLosses, {0: 1, 1: 1, 2: 3});
      expect(nextMatch.match!.round.activeSeatIndex, 0);
    });

    test('session creation, startFirstMatch & sanitizeViewForPlayer hide opponent hands', () {
      final created = (createTableSession(
        tableId: 'tbl-1',
        hostUserId: 'uid-0',
        seats: _makeSeats(3),
      ) as RuleOk<TableSessionState>).value;
      expect(created.status, TableSessionStatus.waiting);

      final started = (startFirstMatch(
        created,
        seed: 2002,
        startingSeatIndex: 1,
      ) as RuleOk<TableSessionState>).value;
      final viewRes = sanitizeViewForPlayer(started, 1);
      expect(viewRes, isA<RuleOk<SanitizedPlayerView>>());
      final view = (viewRes as RuleOk<SanitizedPlayerView>).value;
      expect(view.viewerSeatIndex, 1);
      expect(view.hand.length, 5);
      expect(view.players.map((p) => p.cardCount).toList(), [5, 5, 5]);
      expect(view.drawDeckCount, 20);
      expect(view.topDiscardCard, started.match!.round.discardPile.single);

      final badSeat = sanitizeViewForPlayer(started, 9);
      expect(badSeat, isA<RuleErr<SanitizedPlayerView>>());
      expect(
        (badSeat as RuleErr<SanitizedPlayerView>).code,
        RuleErrorCode.invalidSeat,
      );
    });

    test('getSelectableNextCardsForView and canCommitTurnForView handle Bridge & Jack', () {
      final hand = [
        _card(CardRank.queen, CardSuit.diamonds),
        _card(CardRank.queen, CardSuit.clubs),
        _card(CardRank.jack, CardSuit.spades),
      ];

      // After completing 4-of-a-kind Bridge! (Q,Q on top of 2 Qs), no more cards fit.
      final selectableAfterBridge = getSelectableNextCardsForView(
        seatCount: 2,
        activeSuit: CardSuit.hearts,
        topRank: CardRank.queen,
        consecutiveSameRankCount: 2,
        hand: hand,
        draftCards: [
          _card(CardRank.queen, CardSuit.diamonds),
          _card(CardRank.queen, CardSuit.clubs),
        ],
      );
      expect(selectableAfterBridge, isEmpty);

      // Trailing Jack requires declaredSuit.
      expect(
        canCommitTurnForView(
          seatCount: 2,
          activeSuit: CardSuit.hearts,
          topRank: CardRank.ten,
          consecutiveSameRankCount: 1,
          hand: hand,
          draftCards: [_card(CardRank.jack, CardSuit.spades)],
        ),
        isFalse,
      );
      expect(
        canCommitTurnForView(
          seatCount: 2,
          activeSuit: CardSuit.hearts,
          topRank: CardRank.ten,
          consecutiveSameRankCount: 1,
          hand: hand,
          draftCards: [_card(CardRank.jack, CardSuit.spades)],
          declaredSuit: CardSuit.clubs,
        ),
        isTrue,
      );
    });
  });
}
