import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_preferences_repository.dart';
import 'package:street_bridge/features/lobby/domain/usecases/claim_bots_notice_use_case.dart';

class _MockLobbyPreferencesRepository extends Mock
    implements LobbyPreferencesRepository;

void main() {
  late _MockLobbyPreferencesRepository repository;
  late ClaimBotsNoticeUseCase useCase;

  setUp(() {
    repository = _MockLobbyPreferencesRepository();
    useCase = ClaimBotsNoticeUseCaseImpl(repository);
  });

  test('should show the notice and store the flag the first time', () async {
    when(() => repository.wasBotsNoticeShown).thenReturn(false);
    when(() => repository.markBotsNoticeShown())
        .thenAnswer((_) async => const Right(unit));

    final result = await useCase(const NoParams());

    expect(result, const Right<Failure, bool>(true));
    verify(() => repository.markBotsNoticeShown()).called(1);
  });

  test('should not show the notice again once the flag is stored', () async {
    when(() => repository.wasBotsNoticeShown).thenReturn(true);

    final result = await useCase(const NoParams());

    expect(result, const Right<Failure, bool>(false));
    verifyNever(() => repository.markBotsNoticeShown());
  });

  test('should still show the notice when storing the flag fails', () async {
    when(() => repository.wasBotsNoticeShown).thenReturn(false);
    when(() => repository.markBotsNoticeShown())
        .thenAnswer((_) async => const Left(NetworkFailure()));

    final result = await useCase(const NoParams());

    expect(result, const Right<Failure, bool>(true));
  });
}
