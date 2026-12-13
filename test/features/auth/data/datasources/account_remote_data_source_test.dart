import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/auth/data/datasources/account_remote_data_source.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';

class _MockSupabaseEdgeClient extends Mock implements SupabaseEdgeClient;

void main() {
  late _MockSupabaseEdgeClient edgeClient;
  late AccountRemoteDataSourceImpl dataSource;

  final serverTime = DateTime.utc(2026, 12, 12);

  EdgeResponse reply(Map<String, dynamic> data) =>
      EdgeResponse(data: data, serverTime: serverTime);

  const profileJson = <String, dynamic>{
    'user_id': 'uid-1',
    'guest_code': '4821',
    'display_name': 'NeonAce',
    'account_type': 'registered',
    'created_at': '2026-12-08T18:00:00.000Z',
  };

  setUp(() {
    edgeClient = _MockSupabaseEdgeClient();
    dataSource = AccountRemoteDataSourceImpl(edgeClient);
  });

  test('should read the history count', () async {
    when(() => edgeClient.get('/profiles/history-count'))
        .thenAnswer((_) async => reply({'count': 7}));

    expect(await dataSource.fetchHistoryCount(), 7);
  });

  test('should reject a malformed history count', () {
    when(() => edgeClient.get('/profiles/history-count'))
        .thenAnswer((_) async => reply({'count': 'seven'}));

    expect(dataSource.fetchHistoryCount(), throwsA(isA<ServerException>()));
  });

  test('should pass the nickname as a query parameter', () async {
    when(
      () => edgeClient.get(
        '/profiles/nickname-available',
        queryParameters: {'display_name': 'NeonAce'},
      ),
    ).thenAnswer(
      (_) async => reply({
        'display_name': 'NeonAce',
        'available': false,
        'reason': 'taken',
      }),
    );

    final dto = await dataSource.checkNickname('NeonAce');

    expect(dto.toEntity(), NicknameAvailability.taken);
  });

  test('should register the nickname and decode the profile', () async {
    when(
      () => edgeClient.post(
        '/profiles/register',
        body: {'display_name': 'NeonAce'},
      ),
    ).thenAnswer((_) async => reply(profileJson));

    final dto = await dataSource.register('NeonAce');

    expect(dto.accountType, AccountType.registered);
    expect(dto.displayName, 'NeonAce');
  });

  test('should send the guest token to merge-guest', () async {
    when(
      () => edgeClient.post(
        '/profiles/merge-guest',
        body: {'guest_id_token': 'guest-jwt'},
      ),
    ).thenAnswer(
      (_) async =>
          reply({'merged': true, 'already_merged': false, 'moved_matches': 3}),
    );

    final result = await dataSource.mergeGuest('guest-jwt');

    expect(result.movedMatches, 3);
    expect(result.merged, isTrue);
  });

  test('should propagate REGISTRATION_REQUIRED from ensure', () {
    when(() => edgeClient.post('/profiles/ensure')).thenThrow(
      const ServerException(
        'Registration required.',
        statusCode: 409,
        code: 'REGISTRATION_REQUIRED',
      ),
    );

    expect(
      dataSource.ensureProfile(),
      throwsA(
        isA<ServerException>().having(
          (e) => e.code,
          'code',
          'REGISTRATION_REQUIRED',
        ),
      ),
    );
  });

  test('should wrap an undecodable profile as a ServerException', () {
    when(() => edgeClient.post('/profiles/ensure'))
        .thenAnswer((_) async => reply({'user_id': 1}));

    expect(dataSource.ensureProfile(), throwsA(isA<ServerException>()));
  });
}
