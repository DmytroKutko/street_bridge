import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Single source of truth for the active in-memory anonymous [GuestProfile].
@LazySingleton(as: AuthRepository)
final class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource, this._talker);

  final AuthRemoteDataSource _remoteDataSource;
  final Talker _talker;

  GuestProfile? _currentProfile;

  @override
  GuestProfile? get currentProfile => _currentProfile;

  @override
  Future<Either<Failure, GuestProfile>> ensureFreshGuestSession() async {
    _currentProfile = null;
    try {
      final dto = await _remoteDataSource.ensureFreshGuestSession();
      final profile = dto.toEntity();
      _currentProfile = profile;
      return Right(profile);
    } on AuthException catch (error, stackTrace) {
      if (error.code == AuthRemoteDataSourceImpl.unsupportedPlatformCode) {
        _talker.warning(
          '[AuthRepository] Unsupported platform for anonymous auth.',
        );
        return const Left(UnsupportedPlatformFailure());
      }
      _talker.handle(
        error,
        stackTrace,
        '[AuthRepository] ensureFreshGuestSession auth failure',
      );
      return Left(mapExceptionToFailure(error));
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[AuthRepository] ensureFreshGuestSession failed',
      );
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> signOutGuest() async {
    try {
      await _remoteDataSource.signOut();
      _currentProfile = null;
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _currentProfile = null;
      _talker.handle(error, stackTrace, '[AuthRepository] signOutGuest failed');
      return Left(mapExceptionToFailure(error));
    }
  }
}
