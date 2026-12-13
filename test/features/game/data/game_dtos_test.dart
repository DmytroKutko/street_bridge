import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/game/data/datasources/game_event_parser.dart';
import 'package:street_bridge/features/game/data/dtos/game_dtos.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

Map<String, dynamic> _samplePlayerViewJson({
  String matchStatus = 'in_progress',
  Map<String, dynamic>? pauseState,
}) {
  return <String, dynamic>{
    'match_id': 'match-1',
    'table_id': 'table-1',
    'state_version': 7,
    'match_status': matchStatus,
    'pause_state': pauseState,
    'hand_channel_topic': 'hand:match-1:secret-xyz',
    'view': <String, dynamic>{
      'table_id': 'table-1',
      'host_user_id': 'uid-host',
      'status': 'playing',
      'viewer_seat_index': 0,
      'match_number': 2,
      'match_status': 'in_progress',
      'round_number': 3,
      'hand': [
        {'suit': 'spades', 'rank': '9'},
        {'suit': 'hearts', 'rank': 'J'},
      ],
      'players': [
        {
          'seat_index': 0,
          'user_id': 'uid-host',
          'display_name': 'Guest_8401',
          'card_count': 2,
        },
        {
          'seat_index': 1,
          'user_id': 'uid-guest',
          'display_name': 'Guest_4192',
          'card_count': 5,
        },
      ],
      'draw_deck_count': 14,
      'top_discard_card': {'suit': 'spades', 'rank': '8'},
      'active_suit': 'spades',
      'top_rank': '8',
      'consecutive_same_rank_count': 2,
      'match_scores': {'0': 30, '1': 80},
      'table_losses': {'0': 0, '1': 2},
      'active_seat_index': 0,
      'has_drawn_this_turn': false,
      'uncovered_six_pending': false,
      'winner_seat_index': null,
      'loser_seat_indices': <int>[],
    },
  };
}

void main() {
  group('game_dtos', () {
    test(
      'should parse round_end summary and round_continue gate in a view',
      () {
        final json = _samplePlayerViewJson();
        final viewJson = json['view'] as Map<String, dynamic>;
        viewJson['active_seat_index'] = null;
        viewJson['round_end'] = <String, dynamic>{
          'round_number': 3,
          'reason': 'empty_hand',
          'finisher_seat_index': 1,
          'trailing_jack_count': 0,
          'hand_penalties': {'0': 10, '1': 0},
          'round_score_deltas': {'0': 10, '1': 0},
          'updated_match_scores': {'0': 40, '1': 80},
          'reset_to_zero_seat_indices': <int>[],
          'final_hands': {
            '0': [
              {'suit': 'clubs', 'rank': 'K'},
            ],
            '1': <Object>[],
          },
          'finisher_last_move': [
            {'suit': 'hearts', 'rank': '7'},
            {'suit': 'spades', 'rank': '7'},
          ],
        };
        viewJson['round_continue'] = <String, dynamic>{
          'next_round_lead_seat': 1,
          'confirmed_seat_indices': [1],
          'deadline_at': '2026-12-13T10:01:00.000Z',
        };

        final view = parseMultiplayerPlayerView(json).view;

        expect(view.isAwaitingRoundContinue, isTrue);
        expect(view.roundEnd?.finalHands[0], const [
          PlayingCard(suit: CardSuit.clubs, rank: CardRank.king),
        ]);
        expect(view.roundEnd?.finisherLastMove, const [
          PlayingCard(suit: CardSuit.hearts, rank: CardRank.seven),
          PlayingCard(suit: CardSuit.spades, rank: CardRank.seven),
        ]);
        expect(view.roundContinue?.confirmedSeatIndices, [1]);
        expect(
          view.roundContinue?.deadlineAt,
          DateTime.utc(2026, 12, 13, 10, 1),
        );
      },
    );

    test('should parse round_continue_updated and round_started events', () {
      final events = parseTurnEventList([
        {
          'type': 'round_continue_updated',
          'round_number': 3,
          'confirmed_seat_indices': [0],
          'pending_seat_indices': [1],
          'auto_confirmed_seat_indices': <int>[],
        },
        {'type': 'round_started', 'round_number': 4, 'starting_seat_index': 1},
      ]);
      expect(events, const [
        RoundContinueUpdatedEvent(
          roundNumber: 3,
          confirmedSeatIndices: [0],
          pendingSeatIndices: [1],
          autoConfirmedSeatIndices: [],
        ),
        RoundStartedEvent(roundNumber: 4, startingSeatIndex: 1),
      ]);
    });

    test('should parse MultiplayerPlayerView with snake_case fields and int-key maps', () {
      final pauseJson = <String, dynamic>{
        'disconnected_user_ids': ['uid-guest'],
        'disconnected_display_names': ['Guest_4192'],
        'paused_at': '2026-12-08T18:00:00.000Z',
        'pause_expires_at': '2026-12-08T18:02:00.000Z',
        'grace_window_seconds': 15,
        'timeout_seconds': 120,
      };

      final view = parseMultiplayerPlayerView(
        _samplePlayerViewJson(matchStatus: 'paused', pauseState: pauseJson),
      );

      expect(view.matchId, 'match-1');
      expect(view.tableId, 'table-1');
      expect(view.stateVersion, 7);
      expect(view.matchStatus, MultiplayerMatchStatus.paused);
      expect(view.handChannelTopic, 'hand:match-1:secret-xyz');
      expect(view.pauseState?.disconnectedUserIds, ['uid-guest']);
      expect(view.pauseState?.disconnectedDisplayNames, ['Guest_4192']);
      expect(view.pauseState?.timeoutSeconds, 120);
      expect(view.view.hand, const [
        PlayingCard(suit: CardSuit.spades, rank: CardRank.nine),
        PlayingCard(suit: CardSuit.hearts, rank: CardRank.jack),
      ]);
      expect(view.view.matchScores, const {0: 30, 1: 80});
      expect(view.view.tableLosses, const {0: 0, 1: 2});
      expect(view.view.consecutiveSameRankCount, 2);
      expect(view.isViewerHost, isTrue);
    });

    test('should parse MoveReceipt including all 7 TurnEvent subtypes', () {
      final receiptJson = <String, dynamic>{
        'match_id': 'match-1',
        'move_id': 'move-uuid-1',
        'idempotent_replay': true,
        'state_version': 8,
        'events': [
          {
            'type': 'cards_played',
            'seat_index': 0,
            'cards': [
              {'suit': 'hearts', 'rank': 'J'},
            ],
            'declared_suit': 'diamonds',
            'active_suit': 'diamonds',
            'consecutive_same_rank_count': 1,
          },
          {
            'type': 'card_drawn',
            'seat_index': 1,
            'count': 1,
            'voluntary': true,
          },
          {'type': 'turn_passed', 'seat_index': 1, 'next_seat_index': 0},
          {
            'type': 'penalty_applied',
            'source_seat_index': 0,
            'target_seat_index': 1,
            'draw_count': 2,
            'skip_count': 1,
          },
          {'type': 'deck_reshuffled', 'new_draw_deck_count': 19},
          {
            'type': 'round_ended',
            'round_number': 3,
            'reason': 'bridge',
            'finisher_seat_index': 0,
            'trailing_jack_count': 1,
            'hand_penalties': {'0': 0, '1': 45},
            'round_score_deltas': {'0': -20, '1': 45},
            'updated_match_scores': {'0': 10, '1': 125},
            'reset_to_zero_seat_indices': [1],
          },
          {
            'type': 'match_ended',
            'match_number': 2,
            'reason': 'score_over_limit',
            'winner_seat_index': 0,
            'loser_seat_indices': [1],
            'final_match_scores': {'0': 10, '1': 140},
            'updated_table_losses': {'0': 0, '1': 3},
          },
        ],
        'player_view': _samplePlayerViewJson(),
      };

      final receipt = parseMoveReceipt(receiptJson);

      expect(receipt.matchId, 'match-1');
      expect(receipt.moveId, 'move-uuid-1');
      expect(receipt.idempotentReplay, isTrue);
      expect(receipt.stateVersion, 8);
      expect(receipt.events, hasLength(7));
      expect(receipt.events[0], isA<CardsPlayedEvent>());
      expect(
        (receipt.events[0] as CardsPlayedEvent).declaredSuit,
        CardSuit.diamonds,
      );
      expect(
        receipt.events[1],
        const CardDrawnEvent(seatIndex: 1, count: 1, voluntary: true),
      );
      expect(
        receipt.events[2],
        const TurnPassedEvent(seatIndex: 1, nextSeatIndex: 0),
      );
      expect(
        receipt.events[3],
        const PenaltyAppliedEvent(
          sourceSeatIndex: 0,
          targetSeatIndex: 1,
          drawCount: 2,
          skipCount: 1,
        ),
      );
      expect(
        receipt.events[4],
        const DeckReshuffledEvent(newDrawDeckCount: 19),
      );

      final roundEnded = receipt.events[5] as RoundEndedEvent;
      expect(roundEnded.reason, RoundEndReason.bridge);
      expect(roundEnded.trailingJackCount, 1);
      expect(roundEnded.resetToZeroSeatIndices, [1]);
      expect(roundEnded.roundScoreDeltas, const {0: -20, 1: 45});

      final matchEnded = receipt.events[6] as MatchEndedEvent;
      expect(matchEnded.reason, MatchEndReason.scoreOverLimit);
      expect(matchEnded.winnerSeatIndex, 0);
      expect(matchEnded.loserSeatIndices, [1]);
      expect(matchEnded.updatedTableLosses, const {0: 0, 1: 3});
    });

    test('should parse AbortMatchOutcome and realtime game events safely', () {
      expect(
        parseAbortMatchOutcome({'outcome': 'aborted_to_lobby'}),
        AbortMatchOutcome.abortedToLobby,
      );
      expect(
        parseAbortMatchOutcome({'outcome': 'table_closed'}),
        AbortMatchOutcome.tableClosed,
      );

      final synced = parseGameRealtimeMessage(
        tableId: 'table-1',
        matchId: 'match-1',
        message: RealtimeEventMessage(
          event: 'player_state_synced',
          payload: {
            'match_id': 'match-1',
            'state_version': 9,
            'player_view': _samplePlayerViewJson(),
          },
        ),
      );
      expect(synced, isA<PlayerStateSyncedRealtimeEvent>());

      final foreign = parseGameRealtimeMessage(
        tableId: 'table-1',
        matchId: 'match-1',
        message: const RealtimeEventMessage(
          event: 'table_closed',
          payload: {'table_id': 'other-table', 'reason': 'host_closed'},
        ),
      );
      expect(foreign, isNull);
    });
  });
}
