import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

void main() {
  final baseTime = DateTime.utc(2026, 12, 8, 18);

  SeatedPlayer makeSeat(int index, {bool isHost = false}) => SeatedPlayer(
    seatIndex: index,
    userId: 'uid_$index',
    displayName: 'Guest_100$index',
    isHost: isHost,
    tableLosses: 0,
    isConnected: true,
    joinedAt: baseTime,
  );

  TableInvite makeInvite(
    String id, {
    TableInviteStatus status = TableInviteStatus.pending,
  }) => TableInvite(
    inviteId: id,
    tableId: 'table-1',
    inviterUserId: 'uid_0',
    inviterDisplayName: 'Guest_1000',
    inviteeUserId: 'invitee_$id',
    inviteeDisplayName: 'Guest_90$id',
    status: status,
    createdAt: baseTime,
    expiresAt: baseTime.add(const Duration(minutes: 5)),
  );

  TableLobby makeLobby({
    required List<SeatedPlayer> players,
    List<TableInvite> invites = const [],
  }) => TableLobby(
    tableId: 'table-1',
    hostUserId: 'uid_0',
    status: TableStatus.waiting,
    maxPlayers: 4,
    players: players,
    pendingInvites: invites,
    updatedAt: baseTime,
  );

  group('TableLobby progressive Add Player slots & invariants', () {
    test('should show slot 1 and disable start when only host is seated', () {
      final lobby = makeLobby(players: [makeSeat(0, isHost: true)]);

      expect(lobby.canStartMatch, isFalse);
      expect(lobby.occupiedOpponentSlots, 0);
      expect(lobby.openInviteSlotCount, 3);
      expect(lobby.visibleAddPlayerCount, 1);
      expect(lobby.nextAddPlayerSlotIndex, 1);
    });

    test('should advance to slot 2 after 1st pending invite', () {
      final lobby = makeLobby(
        players: [makeSeat(0, isHost: true)],
        invites: [makeInvite('1')],
      );

      expect(lobby.canStartMatch, isFalse);
      expect(lobby.occupiedOpponentSlots, 1);
      expect(lobby.openInviteSlotCount, 2);
      expect(lobby.visibleAddPlayerCount, 1);
      expect(lobby.nextAddPlayerSlotIndex, 2);
    });

    test(
      'should enable start and advance to slot 2 when 1 guest is seated',
      () {
        final lobby = makeLobby(
          players: [makeSeat(0, isHost: true), makeSeat(1)],
        );

        expect(lobby.canStartMatch, isTrue);
        expect(lobby.occupiedOpponentSlots, 1);
        expect(lobby.openInviteSlotCount, 2);
        expect(lobby.visibleAddPlayerCount, 1);
        expect(lobby.nextAddPlayerSlotIndex, 2);
      },
    );

    test('should advance to slot 3 when 1 guest seated + 1 pending invite', () {
      final lobby = makeLobby(
        players: [makeSeat(0, isHost: true), makeSeat(1)],
        invites: [makeInvite('2')],
      );

      expect(lobby.occupiedOpponentSlots, 2);
      expect(lobby.openInviteSlotCount, 1);
      expect(lobby.visibleAddPlayerCount, 1);
      expect(lobby.nextAddPlayerSlotIndex, 3);
    });

    test('should hide Add Player when all 3 opponent slots are occupied', () {
      final fullByInvites = makeLobby(
        players: [makeSeat(0, isHost: true), makeSeat(1)],
        invites: [makeInvite('2'), makeInvite('3')],
      );
      final fullBySeats = makeLobby(
        players: [
          makeSeat(0, isHost: true),
          makeSeat(1),
          makeSeat(2),
          makeSeat(3),
        ],
      );

      expect(fullByInvites.occupiedOpponentSlots, 3);
      expect(fullByInvites.openInviteSlotCount, 0);
      expect(fullByInvites.visibleAddPlayerCount, 0);
      expect(fullByInvites.nextAddPlayerSlotIndex, isNull);

      expect(fullBySeats.occupiedOpponentSlots, 3);
      expect(fullBySeats.openInviteSlotCount, 0);
      expect(fullBySeats.visibleAddPlayerCount, 0);
      expect(fullBySeats.nextAddPlayerSlotIndex, isNull);
    });

    test('should ignore non-pending invites when computing occupied slots', () {
      final lobby = makeLobby(
        players: [makeSeat(0, isHost: true)],
        invites: [
          makeInvite('1', status: TableInviteStatus.declined),
          makeInvite('2', status: TableInviteStatus.cancelled),
          makeInvite('3', status: TableInviteStatus.expired),
        ],
      );

      expect(lobby.activePendingInvites, isEmpty);
      expect(lobby.occupiedOpponentSlots, 0);
      expect(lobby.nextAddPlayerSlotIndex, 1);
    });
  });

  group('CurrentSessionContext', () {
    test(
      'should compute hasReconnectableMatch from activeMatch.canReconnect',
      () {
        const noMatch = CurrentSessionContext(
          profileUserId: 'uid_0',
          profileGuestCode: '8401',
          profileDisplayName: 'Guest_8401',
          pendingInvites: [],
        );
        const reconnectable = CurrentSessionContext(
          profileUserId: 'uid_0',
          profileGuestCode: '8401',
          profileDisplayName: 'Guest_8401',
          pendingInvites: [],
          activeMatch: ActiveMatchSummary(
            matchId: 'match-1',
            tableId: 'table-1',
            matchNumber: 1,
            status: 'paused',
            stateVersion: 4,
            canReconnect: true,
          ),
        );
        const nonReconnectable = CurrentSessionContext(
          profileUserId: 'uid_0',
          profileGuestCode: '8401',
          profileDisplayName: 'Guest_8401',
          pendingInvites: [],
          activeMatch: ActiveMatchSummary(
            matchId: 'match-1',
            tableId: 'table-1',
            matchNumber: 1,
            status: 'finished',
            stateVersion: 12,
            canReconnect: false,
          ),
        );

        expect(noMatch.hasReconnectableMatch, isFalse);
        expect(reconnectable.hasReconnectableMatch, isTrue);
        expect(nonReconnectable.hasReconnectableMatch, isFalse);
      },
    );
  });
}
