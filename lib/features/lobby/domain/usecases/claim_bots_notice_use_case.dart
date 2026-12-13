import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_preferences_repository.dart';

/// Returns `true` exactly once per device — the first time a bot is added —
/// and stores the flag so the "Playing with bots" notice never shows again.
abstract interface class ClaimBotsNoticeUseCase
    implements UseCase<bool, NoParams>;

@LazySingleton(as: ClaimBotsNoticeUseCase)
final class ClaimBotsNoticeUseCaseImpl implements ClaimBotsNoticeUseCase {
  const ClaimBotsNoticeUseCaseImpl(this._repository);

  final LobbyPreferencesRepository _repository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    if (_repository.wasBotsNoticeShown) {
      return const Right(false);
    }
    // The notice is informational: show it even if persisting the flag
    // failed (the repository already logged it); at worst it shows again.
    await _repository.markBotsNoticeShown();
    return const Right(true);
  }
}
