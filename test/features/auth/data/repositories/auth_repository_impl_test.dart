import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';
import 'package:street_bridge/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource;

class _MockAuthLocalDataSource extends Mock implements AuthLocalDataSource;

void main() {
  late _MockAuthRemoteDataSource remoteDataSource;
  late _MockAuthLocalDataSource localDataSource;
  late Talker talker;
  late AuthRepositoryImpl repository;

  final dto = GuestProfileDto(
    userId: 'uid-1001',
    guestCode: '1001',
    displayName: 'Guest_1001',
    createdAt: DateTime.utc(2026, 12, 8, 18),
  );

  setUpAll(() {
    registerFallbackValue(dto);
  });

  setUp(() {
    remoteDataSource = _MockAuthRemoteDataSource();
    localDataSource = _MockAuthLocalDataSource();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    repository = AuthRepositoryImpl(remoteDataSource, localDataSource, talker);
    when(() => localDataSource.writeCachedProfile(any()))
        .thenAnswer((_) async {});
    when(() => localDataSource.clearCachedProfile()).thenAnswer((_) async {});
  });

  group('AuthRepositoryImpl.ensureGuestSession', () {
    test(
      'should store currentProfile and refresh the local cache on success',
      () async {
        when(() => remoteDataSource.ensureGuestSession())
            .thenAnswer((_) async => dto);

        final result = await repository.ensureGuestSession();

        expect(result, Right<Failure, GuestProfile>(dto.toEntity()));
        expect(repository.currentProfile, dto.toEntity());
        verify(() => localDataSource.writeCachedProfile(dto)).called(1);
      },
    );

    test('should still succeed when caching the profile fails', () async {
      when(() => remoteDataSource.ensureGuestSession())
          .thenAnswer((_) async => dto);
      when(() => localDataSource.writeCachedProfile(any()))
          .thenThrow(const CacheException('Disk full'));

      final result = await repository.ensureGuestSession();

      expect(result, Right<Failure, GuestProfile>(dto.toEntity()));
    });

    test('should surface REGISTRATION_REQUIRED for a registered account without a profile', () async {
      when(() => remoteDataSource.ensureGuestSession()).thenThrow(
        const ServerException(
          'Registration required.',
          statusCode: 409,
          code: 'REGISTRATION_REQUIRED',
        ),
      );

      final result = await repository.ensureGuestSession();

      expect(
        result,
        const Left<Failure, GuestProfile>(
          ServerFailure(
            'Registration required.',
            code: 'REGISTRATION_REQUIRED',
            statusCode: 409,
          ),
        ),
      );
      expect(repository.currentProfile, isNull);
    });

    test('should restore a registered profile with its account type', () async {
      final registered = GuestProfileDto(
        userId: 'uid-1001',
        guestCode: '1001',
        displayName: 'NeonAce',
        createdAt: DateTime.utc(2026, 12, 8, 18),
        accountType: AccountType.registered,
      );
      when(() => remoteDataSource.ensureGuestSession())
          .thenAnswer((_) async => registered);

      final result = await repository.ensureGuestSession();

      expect(result.toNullable()?.isRegistered, isTrue);
    });

    test('should return UnsupportedPlatformFailure when remote reports unsupported platform', () async {
      when(() => remoteDataSource.ensureGuestSession()).thenThrow(
        const AuthException(
          'Unsupported',
          code: AuthRemoteDataSourceImpl.unsupportedPlatformCode,
        ),
      );

      final result = await repository.ensureGuestSession();

      expect(
        result,
        const Left<Failure, GuestProfile>(UnsupportedPlatformFailure()),
      );
      expect(repository.currentProfile, isNull);
      verifyNever(() => localDataSource.writeCachedProfile(any()));
    });

    test(
      'should map NetworkException to NetworkFailure and keep the cache',
      () async {
        when(() => remoteDataSource.ensureGuestSession())
            .thenThrow(const NetworkException('Offline'));

        final result = await repository.ensureGuestSession();

        expect(
          result,
          const Left<Failure, GuestProfile>(NetworkFailure('Offline')),
        );
        verifyNever(() => localDataSource.clearCachedProfile());
      },
    );
  });

  group('AuthRepositoryImpl.getCachedProfile', () {
    test('should return null when nothing is cached', () {
      when(() => localDataSource.readCachedProfile()).thenReturn(null);

      expect(repository.getCachedProfile(), isNull);
    });

    test(
      'should return the cached profile when it belongs to the current UID',
      () {
        when(() => localDataSource.readCachedProfile()).thenReturn(dto);
        when(() => remoteDataSource.currentUid).thenReturn('uid-1001');

        expect(repository.getCachedProfile(), dto.toEntity());
      },
    );

    test(
      'should return the cached profile while the UID is not restored yet',
      () {
        when(() => localDataSource.readCachedProfile()).thenReturn(dto);
        when(() => remoteDataSource.currentUid).thenReturn(null);

        expect(repository.getCachedProfile(), dto.toEntity());
      },
    );

    test(
      'should discard the cache when it belongs to a different UID',
      () async {
        when(() => localDataSource.readCachedProfile()).thenReturn(dto);
        when(() => remoteDataSource.currentUid).thenReturn('uid-other');

        expect(repository.getCachedProfile(), isNull);
        await Future<void>.delayed(Duration.zero);
        verify(() => localDataSource.clearCachedProfile()).called(1);
      },
    );
  });

  group('AuthRepositoryImpl.disconnectGuestSession', () {
    test('should disconnect presence and keep the in-memory profile', () async {
      when(() => remoteDataSource.ensureGuestSession())
          .thenAnswer((_) async => dto);
      when(() => remoteDataSource.disconnectGuestSession())
          .thenAnswer((_) async {});

      await repository.ensureGuestSession();
      final result = await repository.disconnectGuestSession();

      expect(result, const Right<Failure, Unit>(unit));
      expect(repository.currentProfile, dto.toEntity());
      verifyNever(() => localDataSource.clearCachedProfile());
    });

    test('should map disconnect errors to a Failure', () async {
      when(() => remoteDataSource.disconnectGuestSession())
          .thenThrow(const NetworkException('Offline'));

      final result = await repository.disconnectGuestSession();

      expect(result.isLeft(), isTrue);
    });
  });
}
