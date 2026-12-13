import 'package:street_bridge/features/game/domain/rules/deck_rules.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

export 'package:street_bridge/features/game/domain/rules/round_finalizer.dart';
export 'package:street_bridge/features/game/domain/rules/view_rules.dart';

Map<int, int> _buildZeroScores(List<PlayerSeat> seats) =>
    Map<int, int>.unmodifiable({for (final seat in seats) seat.seatIndex: 0});

/// Advances [steps] seats clockwise from [fromSeatIndex].
int advanceSeatClockwise(List<PlayerSeat> seats, int fromSeatIndex, int steps) {
  if (seats.isEmpty) return fromSeatIndex;
  final pos = seats.indexWhere((seat) => seat.seatIndex == fromSeatIndex);
  if (pos < 0) return fromSeatIndex;
  return seats[(pos + steps) % seats.length].seatIndex;
}

/// Ensures the table is actively playing and [actorSeatIndex] holds the turn.
RuleResult<({MatchState match, RoundState round})> assertActiveTurn(
  TableSessionState session,
  int actorSeatIndex,
) {
  if (session.status != TableSessionStatus.playing) {
    return RuleErr(
      RuleErrorCode.invalidSessionStatus,
      'Session status "${session.status.wireValue}" does not accept gameplay '
      'actions.',
    );
  }
  final match = session.match;
  if (match == null || match.status != MatchStatus.inProgress) {
    return const RuleErr(
      RuleErrorCode.matchNotActive,
      'No active match is in progress.',
    );
  }
  if (match.roundContinue != null) {
    return const RuleErr(
      RuleErrorCode.roundAwaitingContinue,
      'The round has ended; waiting for every player to continue.',
    );
  }
  if (!session.seats.any((seat) => seat.seatIndex == actorSeatIndex)) {
    return RuleErr(
      RuleErrorCode.invalidSeat,
      'Seat $actorSeatIndex is not seated at this table.',
    );
  }
  if (match.round.activeSeatIndex != actorSeatIndex) {
    return RuleErr(
      RuleErrorCode.notActivePlayer,
      "It is seat ${match.round.activeSeatIndex}'s turn, "
      'not seat $actorSeatIndex.',
    );
  }
  return RuleOk((match: match, round: match.round));
}

/// Creates an initial waiting table session for 2 to 4 human players.
RuleResult<TableSessionState> createTableSession({
  required String tableId,
  required String hostUserId,
  required List<PlayerSeat> seats,
}) {
  if (seats.length < minPlayers || seats.length > maxPlayers) {
    return const RuleErr(
      RuleErrorCode.invalidPlayerCount,
      'Street Bridge requires $minPlayers to $maxPlayers players.',
    );
  }
  if ({for (final seat in seats) seat.seatIndex}.length != seats.length) {
    return const RuleErr(
      RuleErrorCode.invalidSeat,
      'Duplicate seatIndex values in table.',
    );
  }

  return RuleOk(
    TableSessionState(
      tableId: tableId,
      hostUserId: hostUserId,
      status: TableSessionStatus.waiting,
      seats: List<PlayerSeat>.unmodifiable(seats),
      tableLosses: _buildZeroScores(seats),
      match: null,
    ),
  );
}

RuleResult<TableSessionState> _dealMatchIntoSession(
  TableSessionState session, {
  required int matchNumber,
  required int leadSeat,
  required int seed,
}) {
  final dealt = dealInitialRound(
    seats: session.seats,
    roundNumber: 1,
    startingSeatIndex: leadSeat,
    seed: seed,
  );
  if (dealt is RuleErr<RoundState>) {
    return RuleErr(dealt.code, dealt.message);
  }
  return RuleOk(
    session.copyWith(
      status: TableSessionStatus.playing,
      match: MatchState(
        matchNumber: matchNumber,
        status: MatchStatus.inProgress,
        matchScores: _buildZeroScores(session.seats),
        winnerSeatIndex: null,
        loserSeatIndices: const <int>[],
        round: (dealt as RuleOk<RoundState>).value,
      ),
    ),
  );
}

/// Starts Match 1 from a `waiting` table session using a deterministic [seed].
RuleResult<TableSessionState> startFirstMatch(
  TableSessionState session, {
  required int seed,
  int? startingSeatIndex,
}) {
  if (session.status != TableSessionStatus.waiting) {
    return RuleErr(
      RuleErrorCode.invalidSessionStatus,
      'Cannot start initial match from status "${session.status.wireValue}".',
    );
  }
  if (session.seats.isEmpty) {
    return const RuleErr(
      RuleErrorCode.invalidPlayerCount,
      'Table has no seated players.',
    );
  }
  return _dealMatchIntoSession(
    session,
    matchNumber: 1,
    leadSeat: startingSeatIndex ?? session.seats.first.seatIndex,
    seed: seed,
  );
}

/// Host "Play Again" transition from `match_finished`: resets `matchScores` to
/// `0`, preserves `tableLosses`, and increments `matchNumber`.
RuleResult<TableSessionState> startNextMatch(
  TableSessionState session, {
  required int seed,
  int? startingSeatIndex,
}) {
  final currentMatch = session.match;
  if (session.status != TableSessionStatus.matchFinished ||
      currentMatch == null) {
    return const RuleErr(
      RuleErrorCode.invalidSessionStatus,
      'Next match can only start after the current match finishes.',
    );
  }
  if (session.seats.isEmpty) {
    return const RuleErr(
      RuleErrorCode.invalidPlayerCount,
      'Table has no seated players.',
    );
  }
  return _dealMatchIntoSession(
    session,
    matchNumber: currentMatch.matchNumber + 1,
    leadSeat:
        startingSeatIndex ??
        currentMatch.winnerSeatIndex ??
        session.seats.first.seatIndex,
    seed: seed,
  );
}
