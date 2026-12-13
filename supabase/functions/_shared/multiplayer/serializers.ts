import type {
  Card,
  RoundEndSummary,
  SanitizedPlayerView,
  TurnEvent,
} from "../game_rules/index.ts";
import type {
  ActiveMatchSummary,
  MatchHistorySummaryPayload,
  MatchPauseState,
  MoveReceipt,
  MultiplayerPlayerView,
  SeatedPlayer,
  TableInvite,
  TableLobby,
} from "./types.ts";

export function serializeSeatedPlayer(
  player: SeatedPlayer,
): Record<string, unknown> {
  return {
    seat_index: player.seatIndex,
    user_id: player.userId,
    display_name: player.displayName,
    is_host: player.isHost,
    table_losses: player.tableLosses,
    is_connected: player.isConnected,
    joined_at: player.joinedAt,
    is_bot: player.isBot,
  };
}

export function serializeTableInvite(
  invite: TableInvite,
): Record<string, unknown> {
  return {
    invite_id: invite.inviteId,
    table_id: invite.tableId,
    inviter_user_id: invite.inviterUserId,
    inviter_display_name: invite.inviterDisplayName,
    invitee_user_id: invite.inviteeUserId,
    invitee_display_name: invite.inviteeDisplayName,
    status: invite.status,
    created_at: invite.createdAt,
    expires_at: invite.expiresAt,
  };
}

export function serializeTableLobby(
  lobby: TableLobby,
): Record<string, unknown> {
  return {
    table_id: lobby.tableId,
    host_user_id: lobby.hostUserId,
    status: lobby.status,
    max_players: lobby.maxPlayers,
    players: lobby.players.map(serializeSeatedPlayer),
    pending_invites: lobby.pendingInvites.map(serializeTableInvite),
    active_match_id: lobby.activeMatchId,
    updated_at: lobby.updatedAt,
  };
}

export function serializeMatchPauseState(
  pauseState: MatchPauseState,
): Record<string, unknown> {
  return {
    disconnected_user_ids: [...pauseState.disconnectedUserIds],
    disconnected_display_names: [...pauseState.disconnectedDisplayNames],
    paused_at: pauseState.pausedAt,
    pause_expires_at: pauseState.pauseExpiresAt,
    grace_window_seconds: pauseState.graceWindowSeconds,
    timeout_seconds: pauseState.timeoutSeconds,
  };
}

export function serializeActiveMatchSummary(
  summary: ActiveMatchSummary,
): Record<string, unknown> {
  return {
    match_id: summary.matchId,
    table_id: summary.tableId,
    match_number: summary.matchNumber,
    status: summary.status,
    state_version: summary.stateVersion,
    pause_state: summary.pauseState
      ? serializeMatchPauseState(summary.pauseState)
      : null,
    can_reconnect: summary.canReconnect,
  };
}

export function serializeSanitizedPlayerView(
  view: SanitizedPlayerView,
): Record<string, unknown> {
  return {
    table_id: view.tableId,
    host_user_id: view.hostUserId,
    status: view.status,
    viewer_seat_index: view.viewerSeatIndex,
    match_number: view.matchNumber,
    match_status: view.matchStatus,
    round_number: view.roundNumber,
    hand: view.hand.map((card) => ({ suit: card.suit, rank: card.rank })),
    players: view.players.map((seat) => ({
      seat_index: seat.seatIndex,
      user_id: seat.userId,
      display_name: seat.displayName,
      card_count: seat.cardCount,
      is_bot: seat.isBot,
    })),
    draw_deck_count: view.drawDeckCount,
    top_discard_card: view.topDiscardCard
      ? { suit: view.topDiscardCard.suit, rank: view.topDiscardCard.rank }
      : null,
    active_suit: view.activeSuit,
    top_rank: view.topRank,
    consecutive_same_rank_count: view.consecutiveSameRankCount,
    match_scores: { ...view.matchScores },
    table_losses: { ...view.tableLosses },
    active_seat_index: view.activeSeatIndex,
    has_drawn_this_turn: view.hasDrawnThisTurn,
    uncovered_six_pending: view.uncoveredSixPending,
    winner_seat_index: view.winnerSeatIndex,
    loser_seat_indices: [...view.loserSeatIndices],
    round_end: view.roundEnd ? serializeRoundEndSummary(view.roundEnd) : null,
    round_continue: view.roundContinue
      ? {
        next_round_lead_seat: view.roundContinue.nextRoundLeadSeat,
        confirmed_seat_indices: [...view.roundContinue.confirmedSeatIndices],
        deadline_at: view.roundContinue.deadlineAt,
      }
      : null,
  };
}

function serializeCard(card: Card): Record<string, unknown> {
  return { suit: card.suit, rank: card.rank };
}

function serializeSeatCards(
  hands: Readonly<Record<number, readonly Card[]>>,
): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const [seat, cards] of Object.entries(hands)) {
    out[seat] = cards.map(serializeCard);
  }
  return out;
}

/** Serializes the public end-of-round tally (remaining hands + last move). */
export function serializeRoundEndSummary(
  summary: RoundEndSummary,
): Record<string, unknown> {
  return {
    round_number: summary.roundNumber,
    reason: summary.reason,
    finisher_seat_index: summary.finisherSeatIndex,
    trailing_jack_count: summary.trailingJackCount,
    hand_penalties: { ...summary.handPenalties },
    round_score_deltas: { ...summary.roundScoreDeltas },
    updated_match_scores: { ...summary.updatedMatchScores },
    reset_to_zero_seat_indices: [...summary.resetToZeroSeatIndices],
    final_hands: serializeSeatCards(summary.finalHands),
    finisher_last_move: summary.finisherLastMove?.map(serializeCard) ?? null,
  };
}

export function serializeMultiplayerPlayerView(
  playerView: MultiplayerPlayerView,
): Record<string, unknown> {
  return {
    match_id: playerView.matchId,
    table_id: playerView.tableId,
    state_version: playerView.stateVersion,
    match_status: playerView.matchStatus,
    pause_state: playerView.pauseState
      ? serializeMatchPauseState(playerView.pauseState)
      : null,
    hand_channel_topic: playerView.handChannelTopic,
    view: serializeSanitizedPlayerView(playerView.view),
  };
}

export function serializeTurnEvent(
  event: TurnEvent,
): Record<string, unknown> {
  switch (event.type) {
    case "cards_played":
      return {
        type: event.type,
        seat_index: event.seatIndex,
        cards: event.cards.map((c) => ({ suit: c.suit, rank: c.rank })),
        ...(event.declaredSuit !== undefined
          ? { declared_suit: event.declaredSuit }
          : {}),
        active_suit: event.activeSuit,
        consecutive_same_rank_count: event.consecutiveSameRankCount,
      };
    case "card_drawn":
      return {
        type: event.type,
        seat_index: event.seatIndex,
        count: event.count,
        voluntary: event.voluntary,
      };
    case "turn_passed":
      return {
        type: event.type,
        seat_index: event.seatIndex,
        next_seat_index: event.nextSeatIndex,
      };
    case "penalty_applied":
      return {
        type: event.type,
        source_seat_index: event.sourceSeatIndex,
        target_seat_index: event.targetSeatIndex,
        draw_count: event.drawCount,
        skip_count: event.skipCount,
      };
    case "deck_reshuffled":
      return {
        type: event.type,
        new_draw_deck_count: event.newDrawDeckCount,
      };
    case "round_ended":
      return {
        type: event.type,
        round_number: event.roundNumber,
        reason: event.reason,
        finisher_seat_index: event.finisherSeatIndex,
        trailing_jack_count: event.trailingJackCount,
        hand_penalties: { ...event.handPenalties },
        round_score_deltas: { ...event.roundScoreDeltas },
        updated_match_scores: { ...event.updatedMatchScores },
        reset_to_zero_seat_indices: [...event.resetToZeroSeatIndices],
        final_hands: serializeSeatCards(event.finalHands),
        finisher_last_move: event.finisherLastMove?.map(serializeCard) ?? null,
      };
    case "round_continue_updated":
      return {
        type: event.type,
        round_number: event.roundNumber,
        confirmed_seat_indices: [...event.confirmedSeatIndices],
        pending_seat_indices: [...event.pendingSeatIndices],
        auto_confirmed_seat_indices: [...event.autoConfirmedSeatIndices],
      };
    case "round_started":
      return {
        type: event.type,
        round_number: event.roundNumber,
        starting_seat_index: event.startingSeatIndex,
      };
    case "match_ended":
      return {
        type: event.type,
        match_number: event.matchNumber,
        reason: event.reason,
        winner_seat_index: event.winnerSeatIndex,
        loser_seat_indices: [...event.loserSeatIndices],
        final_match_scores: { ...event.finalMatchScores },
        updated_table_losses: { ...event.updatedTableLosses },
      };
  }
}

export function serializeMoveReceipt(
  receipt: MoveReceipt,
): Record<string, unknown> {
  return {
    match_id: receipt.matchId,
    move_id: receipt.moveId,
    idempotent_replay: receipt.idempotentReplay,
    state_version: receipt.stateVersion,
    events: receipt.events.map(serializeTurnEvent),
    player_view: serializeMultiplayerPlayerView(receipt.playerView),
  };
}

export function serializeMatchHistorySummary(
  summary: MatchHistorySummaryPayload,
): Record<string, unknown> {
  return {
    match_number: summary.matchNumber,
    end_reason: summary.endReason,
    winner_seat_index: summary.winnerSeatIndex,
    loser_seat_indices: [...summary.loserSeatIndices],
    with_bots: summary.withBots,
    players: summary.players.map((p) => ({
      seat_index: p.seatIndex,
      user_id: p.userId,
      display_name: p.displayName,
      final_match_score: p.finalMatchScore,
      table_losses_after: p.tableLossesAfter,
      is_winner: p.isWinner,
      is_loser: p.isLoser,
      is_bot: p.isBot,
    })),
  };
}
