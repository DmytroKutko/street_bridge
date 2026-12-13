import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_merge_result_dto.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';
import 'package:street_bridge/features/auth/data/dtos/nickname_availability_dto.dart';

/// Thin Edge Function wrapper for the registered-account endpoints of the
/// `profiles` function. Every call carries the current Firebase ID token.
abstract interface class AccountRemoteDataSource {
  /// `POST /profiles/ensure` without connecting Realtime; throws
  /// `ServerException(code: REGISTRATION_REQUIRED)` for a registered Firebase
  /// user without a profile.
  Future<GuestProfileDto> ensureProfile();

  /// `GET /profiles/history-count` → completed matches of the caller.
  Future<int> fetchHistoryCount();

  /// `GET /profiles/nickname-available?display_name=...`.
  Future<NicknameAvailabilityDto> checkNickname(String displayName);

  /// `POST /profiles/register {display_name}`.
  Future<GuestProfileDto> register(String displayName);

  /// `POST /profiles/merge-guest {guest_id_token}`.
  Future<GuestMergeResultDto> mergeGuest(String guestIdToken);
}

@LazySingleton(as: AccountRemoteDataSource)
final class AccountRemoteDataSourceImpl implements AccountRemoteDataSource {
  const AccountRemoteDataSourceImpl(this._edgeClient);

  final SupabaseEdgeClient _edgeClient;

  @override
  Future<GuestProfileDto> ensureProfile() async {
    final response = await _edgeClient.post('/profiles/ensure');
    return _decode<GuestProfileDto>(
      response.data,
      GuestProfileDto.fromJson,
      '/ensure',
    );
  }

  @override
  Future<int> fetchHistoryCount() async {
    final response = await _edgeClient.get('/profiles/history-count');
    final count = response.data['count'];
    if (count is! num) {
      throw const ServerException(
        'Malformed payload returned by /profiles/history-count.',
        statusCode: 500,
        code: 'INTERNAL_ERROR',
      );
    }
    return count.toInt();
  }

  @override
  Future<NicknameAvailabilityDto> checkNickname(String displayName) async {
    final response = await _edgeClient.get(
      '/profiles/nickname-available',
      queryParameters: {'display_name': displayName},
    );
    return _decode<NicknameAvailabilityDto>(
      response.data,
      NicknameAvailabilityDto.fromJson,
      '/nickname-available',
    );
  }

  @override
  Future<GuestProfileDto> register(String displayName) async {
    final response = await _edgeClient.post(
      '/profiles/register',
      body: {'display_name': displayName},
    );
    return _decode<GuestProfileDto>(
      response.data,
      GuestProfileDto.fromJson,
      '/register',
    );
  }

  @override
  Future<GuestMergeResultDto> mergeGuest(String guestIdToken) async {
    final response = await _edgeClient.post(
      '/profiles/merge-guest',
      body: {'guest_id_token': guestIdToken},
    );
    return _decode<GuestMergeResultDto>(
      response.data,
      GuestMergeResultDto.fromJson,
      '/merge-guest',
    );
  }

  T _decode<T>(
    Map<String, dynamic> data,
    T Function(Map<String, dynamic>) fromJson,
    String path,
  ) {
    try {
      return fromJson(data);
    } on Object catch (error) {
      throw ServerException(
        'Malformed payload returned by /profiles$path.',
        statusCode: 500,
        code: 'INTERNAL_ERROR',
        cause: error,
      );
    }
  }
}
