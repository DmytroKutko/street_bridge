import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/features/game/data/datasources/game_remote_data_source.dart';
import 'package:street_bridge/features/game/data/repositories/game_repository_impl.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockRemote extends Mock implements GameRemoteDataSource;

void main() {
  late _MockRemote remote;
  late GameRepositoryImpl repository;

  setUp(() {
    remote = _MockRemote();
    repository = GameRepositoryImpl(
      remote,
      Talker(settings: TalkerSettings(enabled: false)),
    );
    when(remote.leaveTableChannel).thenAnswer((_) async {});
  });

  const forbidden = ServerException(
    'Not a participant',
    statusCode: 403,
    code: 'FORBIDDEN',
  );

  test('a FORBIDDEN resync leaves the table channels', () async {
    when(() => remote.getMatchState('m-1')).thenThrow(forbidden);

    final result = await repository.getMatchState('m-1');

    expect(result.getLeft().toNullable()?.code, 'FORBIDDEN');
    verify(remote.leaveTableChannel).called(1);
  });

  test('a FORBIDDEN resume leaves the table channels', () async {
    when(() => remote.resumeMatch('m-1')).thenThrow(forbidden);

    final result = await repository.resumeMatch('m-1');

    expect(result.getLeft().toNullable()?.code, 'FORBIDDEN');
    verify(remote.leaveTableChannel).called(1);
  });

  test('other resync failures keep the channels', () async {
    when(() => remote.getMatchState('m-1'))
        .thenThrow(const NetworkException('offline'));

    await repository.getMatchState('m-1');

    verifyNever(remote.leaveTableChannel);
  });
}
