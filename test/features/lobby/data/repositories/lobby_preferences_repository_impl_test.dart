import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/lobby/data/repositories/lobby_preferences_repository_impl.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockReactivePreferences extends Mock implements ReactivePreferences;

void main() {
  late _MockReactivePreferences preferences;
  late LobbyPreferencesRepositoryImpl repository;

  setUp(() {
    preferences = _MockReactivePreferences();
    repository = LobbyPreferencesRepositoryImpl(
      preferences,
      Talker(settings: TalkerSettings(enabled: false)),
    );
  });

  test('should read the bots notice flag from preferences', () {
    when(() => preferences.get(PreferenceKeys.lobbyBotsNoticeShown))
        .thenReturn(true);

    expect(repository.wasBotsNoticeShown, isTrue);
  });

  test('should persist the bots notice flag as true', () async {
    when(() => preferences.put(PreferenceKeys.lobbyBotsNoticeShown, true))
        .thenAnswer((_) async {});

    final result = await repository.markBotsNoticeShown();

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => preferences.put(PreferenceKeys.lobbyBotsNoticeShown, true))
        .called(1);
  });

  test('should register the bots notice key in the allow list', () {
    expect(
      PreferenceKeys.allowList,
      contains(PreferenceKeys.lobbyBotsNoticeShown.name),
    );
  });
}
