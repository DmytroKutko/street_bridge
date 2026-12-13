import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:street_bridge/features/lobby/domain/usecases/add_bot_use_case.dart';

class _MockLobbyRepository extends Mock implements LobbyRepository;

void main() {
  late _MockLobbyRepository repository;
  late AddBotUseCase useCase;

  final lobby = TableLobby(
    tableId: 'table-1',
    hostUserId: 'host-1',
    status: TableStatus.waiting,
    maxPlayers: 4,
    players: [
      SeatedPlayer(
        seatIndex: 1,
        userId: 'bot:1234',
        displayName: 'Bot_1234',
        isHost: false,
        tableLosses: 0,
        isConnected: true,
        joinedAt: DateTime.utc(2026, 12, 8),
        isBot: true,
      ),
    ],
    pendingInvites: const [],
    updatedAt: DateTime.utc(2026, 12, 8),
  );

  setUp(() {
    repository = _MockLobbyRepository();
    useCase = AddBotUseCaseImpl(repository);
  });

  test('should return the updated lobby from the repository', () async {
    when(() => repository.addBot('table-1'))
        .thenAnswer((_) async => Right(lobby));

    final result = await useCase(const AddBotParams(tableId: 'table-1'));

    expect(result, Right<Failure, TableLobby>(lobby));
    verify(() => repository.addBot('table-1')).called(1);
  });

  test('should forward TABLE_FULL failures', () async {
    const failure = ServerFailure('Table is full.', code: 'TABLE_FULL');
    when(() => repository.addBot('table-1'))
        .thenAnswer((_) async => const Left(failure));

    final result = await useCase(const AddBotParams(tableId: 'table-1'));

    expect(result, const Left<Failure, TableLobby>(failure));
  });
}
