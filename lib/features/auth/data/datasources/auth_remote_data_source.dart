import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';

/// Thin remote I/O wrapper orchestrating anonymous sign-in, profile ensure,
/// global Realtime registration, and SFX preload.
abstract interface class AuthRemoteDataSource {
  Future<GuestProfileDto> ensureFreshGuestSession();

  Future<void> signOut();
}

@LazySingleton(as: AuthRemoteDataSource)
final class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(
    this._authService,
    this._edgeClient,
    this._realtimeService,
    this._audioService,
  );

  static const String unsupportedPlatformCode = 'UNSUPPORTED_PLATFORM';

  final AnonymousAuthService _authService;
  final SupabaseEdgeClient _edgeClient;
  final RealtimeConnectionService _realtimeService;
  final AudioService _audioService;

  @override
  Future<GuestProfileDto> ensureFreshGuestSession() async {
    final AnonymousSession session;
    try {
      session = await _authService.signInFreshAnonymous();
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw AuthException(
        'Failed to start fresh anonymous session.',
        code: 'UNAUTHORIZED',
        cause: error,
      );
    }

    if (!session.isPlatformSupported) {
      throw const AuthException(
        'Multiplayer authentication is not supported on this platform.',
        code: unsupportedPlatformCode,
      );
    }

    if (!session.isSignedIn) {
      throw const AuthException(
        'Anonymous sign-in returned an empty session.',
        code: 'UNAUTHORIZED',
      );
    }

    final response = await _edgeClient.post('/profiles/ensure');
    final GuestProfileDto dto;
    try {
      dto = GuestProfileDto.fromJson(response.data);
    } on Object catch (error) {
      throw ServerException(
        'Malformed guest profile payload returned by /profiles/ensure.',
        statusCode: 500,
        code: 'INTERNAL_ERROR',
        cause: error,
      );
    }

    await _realtimeService.connectGlobalSession(
      userId: dto.userId,
      guestCode: dto.guestCode,
      displayName: dto.displayName,
    );
    await _audioService.preloadAll();

    return dto;
  }

  @override
  Future<void> signOut() async {
    await _realtimeService.disconnectGlobalSession();
    try {
      await _authService.signOut();
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw AuthException(
        'Failed to sign out anonymous guest session.',
        code: 'UNAUTHORIZED',
        cause: error,
      );
    }
  }
}
