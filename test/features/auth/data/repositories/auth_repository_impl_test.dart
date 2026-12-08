import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';
import 'package:street_bridge/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource;

void main() {
  late _MockAuthRemoteDataSource remoteDataSource;
  late Talker talker;
  late AuthRepositoryImpl repository;

  final dto = GuestProfileDto(
    userId: 'uid-1001',
    guestCode: '1001',
    displayName: 'Guest_1001',
    createdAt: DateTime.utc(2026, 12, 8, 18),
  );

  setUp(() {
    remoteDataSource = _MockAuthRemoteDataSource();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    repository = AuthRepositoryImpl(remoteDataSource, talker);
  });

  group('AuthRepositoryImpl', () {
    test('should store currentProfile in memory when ensureFreshGuestSession succeeds', () async {
      when(() => remoteDataSource.ensureFreshGuestSession())
          .thenAnswer((_) async => dto);

      final result = await repository.ensureFreshGuestSession();

      expect(result, Right<Failure, GuestProfile>(dto.toEntity()));
      expect(repository.currentProfile, dto.toEntity());
    });

    test('should return UnsupportedPlatformFailure when remote reports unsupported platform', () async {
      when(() => remoteDataSource.ensureFreshGuestSession()).thenThrow(
        const AuthException(
          'Unsupported',
          code: AuthRemoteDataSourceImpl.unsupportedPlatformCode,
        ),
      );

      final result = await repository.ensureFreshGuestSession();

      expect(
        result,
        const Left<Failure, GuestProfile>(UnsupportedPlatformFailure()),
      );
      expect(repository.currentProfile, isNull);
    });

    test(
      'should map NetworkException to NetworkFailure on bootstrap failure',
      () async {
        when(() => remoteDataSource.ensureFreshGuestSession())
            .thenThrow(const NetworkException('Offline'));

        final result = await repository.ensureFreshGuestSession();

        expect(
          result,
          const Left<Failure, GuestProfile>(NetworkFailure('Offline')),
        );
      },
    );

    test('should clear currentProfile when signOutGuest succeeds', () async {
      when(() => remoteDataSource.ensureFreshGuestSession())
          .thenAnswer((_) async => dto);
      when(() => remoteDataSource.signOut()).thenAnswer((_) async {});

      await repository.ensureFreshGuestSession();
      expect(repository.currentProfile, isNotNull);

      final signOutResult = await repository.signOutGuest();

      expect(signOutResult, const Right<Failure, Unit>(unit));
      expect(repository.currentProfile, isNull);
    });
  });
}
