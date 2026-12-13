import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';
import 'package:street_bridge/features/game/domain/usecases/advance_bot_turn_use_case.dart';

class _MockGameRepository extends Mock implements GameRepository;

void main() {
  late _MockGameRepository repository;
  late AdvanceBotTurnUseCase useCase;

  setUp(() {
    repository = _MockGameRepository();
    useCase = AdvanceBotTurnUseCaseImpl(repository);
  });

  test('should call the repository with the expected version', () async {
    when(
      () => repository.advanceBotTurn(matchId: 'match-1', expectedVersion: 7),
    ).thenAnswer((_) async => const Left(NetworkFailure()));

    final result = await useCase(
      const AdvanceBotTurnParams(matchId: 'match-1', expectedVersion: 7),
    );

    expect(result, const Left<Failure, BotMoveResult>(NetworkFailure()));
    verify(
      () => repository.advanceBotTurn(matchId: 'match-1', expectedVersion: 7),
    ).called(1);
  });
}
