import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

/// Domain contract for private invite-only table lobbies, player search,
/// invitations, seat moderation, match launch, and table Realtime updates.
abstract interface class LobbyRepository {
  Future<Either<Failure, TableLobby>> createTable();

  Future<Either<Failure, CurrentSessionContext>> getCurrentSession();

  Future<Either<Failure, List<PlayerSearchResult>>> searchPlayers({
    required String digits,
    int limit = 20,
  });

  Future<Either<Failure, TableLobby>> invitePlayer({
    required String tableId,
    required String inviteeUserId,
  });

  Future<Either<Failure, TableLobby>> cancelInvite({
    required String tableId,
    required String inviteId,
  });

  Future<Either<Failure, RespondInviteResult>> respondInvite({
    required String inviteId,
    required InviteResponseAction action,
  });

  Future<Either<Failure, TableLobby>> kickPlayer({
    required String tableId,
    required String targetUserId,
  });

  /// Seats a server-driven bot in the next open slot (host only).
  Future<Either<Failure, TableLobby>> addBot(String tableId);

  Future<Either<Failure, StartMatchResult>> startMatch(String tableId);

  Future<Either<Failure, StartMatchResult>> playAgain(String tableId);

  Future<Either<Failure, String>> leaveTable(String tableId);

  Future<Either<Failure, Unit>> closeTable(String tableId);

  Stream<Either<Failure, LobbyRealtimeEvent>> watchTableLobby({
    required String tableId,
    String? userId,
    String? displayName,
    int? seatIndex,
  });
}
