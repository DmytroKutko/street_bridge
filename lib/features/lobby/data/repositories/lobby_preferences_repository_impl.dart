import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_preferences_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

@LazySingleton(as: LobbyPreferencesRepository)
final class LobbyPreferencesRepositoryImpl
    implements LobbyPreferencesRepository {
  const LobbyPreferencesRepositoryImpl(this._preferences, this._talker);

  final ReactivePreferences _preferences;
  final Talker _talker;

  @override
  bool get wasBotsNoticeShown =>
      _preferences.get(PreferenceKeys.lobbyBotsNoticeShown);

  @override
  Future<Either<Failure, Unit>> markBotsNoticeShown() async {
    try {
      await _preferences.put(PreferenceKeys.lobbyBotsNoticeShown, true);
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[LobbyPreferencesRepository] markBotsNoticeShown failed',
      );
      return Left(mapExceptionToFailure(error));
    }
  }
}
