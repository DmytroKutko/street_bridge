import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Single source of truth for the active [GuestProfile] (anonymous guest or
/// restored registered account): the `/profiles/ensure` response wins, the
/// local cache is only a fast hint.
@LazySingleton(as: AuthRepository)
final class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
    this._talker,
  );

  final AuthRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _localDataSource;
  final Talker _talker;

  GuestProfile? _currentProfile;

  @override
  GuestProfile? get currentProfile => _currentProfile;

  @override
  GuestProfile? getCachedProfile() {
    final cached = _localDataSource.readCachedProfile();
    if (cached == null) {
      return null;
    }
    final uid = _remoteDataSource.currentUid;
    if (uid != null && uid != cached.userId) {
      unawaited(_clearCache());
      return null;
    }
    return cached.toEntity();
  }

  @override
  Future<Either<Failure, GuestProfile>> ensureGuestSession() async {
    _currentProfile = null;
    try {
      final dto = await _remoteDataSource.ensureGuestSession();
      final profile = dto.toEntity();
      _currentProfile = profile;
      await _writeCache(dto);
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
        '[AuthRepository] ensureGuestSession auth failure',
      );
      return Left(mapExceptionToFailure(error));
    } on ServerException catch (error, stackTrace) {
      // A registered Firebase user without a profile (interrupted sign-up):
      // an expected state the splash routes to the nickname screen.
      if (error.code == AuthFailureCodes.registrationRequired) {
        _talker.info('[AuthRepository] registered account needs a nickname.');
      } else {
        _talker.handle(
          error,
          stackTrace,
          '[AuthRepository] ensureGuestSession failed',
        );
      }
      return Left(mapExceptionToFailure(error));
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[AuthRepository] ensureGuestSession failed',
      );
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> disconnectGuestSession() async {
    try {
      await _remoteDataSource.disconnectGuestSession();
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[AuthRepository] disconnectGuestSession failed',
      );
      return Left(mapExceptionToFailure(error));
    }
  }

  Future<void> _writeCache(GuestProfileDto dto) async {
    try {
      await _localDataSource.writeCachedProfile(dto);
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[AuthRepository] Failed to cache guest profile',
      );
    }
  }

  Future<void> _clearCache() async {
    try {
      await _localDataSource.clearCachedProfile();
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[AuthRepository] Failed to clear stale guest profile cache',
      );
    }
  }
}
