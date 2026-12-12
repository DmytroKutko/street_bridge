import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';

class _InMemoryReactivePreferences implements ReactivePreferences {
  final Map<String, Object?> store = <String, Object?>{};
  bool throwOnPut = false;

  @override
  T get<T>(PreferenceKey<T> key) {
    final value = store[key.name];
    return value is T ? value : key.defaultValue;
  }

  @override
  Future<void> put<T>(PreferenceKey<T> key, T value) async {
    if (throwOnPut) {
      throw const CacheException('Disk full');
    }
    store[key.name] = value;
  }

  @override
  Future<void> delete<T>(PreferenceKey<T> key) async {
    store.remove(key.name);
  }

  @override
  Stream<T> watch<T>(PreferenceKey<T> key) => Stream<T>.value(get(key));

  @override
  Future<void> dispose() async {}
}

void main() {
  late _InMemoryReactivePreferences preferences;
  late AuthLocalDataSourceImpl dataSource;

  final dto = GuestProfileDto(
    userId: 'uid-4821',
    guestCode: '4821',
    displayName: 'Guest_4821',
    createdAt: DateTime.utc(2026, 12, 8, 18),
  );

  setUp(() {
    preferences = _InMemoryReactivePreferences();
    dataSource = AuthLocalDataSourceImpl(preferences);
  });

  group('AuthLocalDataSourceImpl', () {
    test('returns null when no profile is cached', () {
      expect(dataSource.readCachedProfile(), isNull);
    });

    test('round-trips the cached guest profile', () async {
      await dataSource.writeCachedProfile(dto);

      final cached = dataSource.readCachedProfile();

      expect(cached?.userId, 'uid-4821');
      expect(cached?.guestCode, '4821');
      expect(cached?.displayName, 'Guest_4821');
      expect(cached?.createdAt, DateTime.utc(2026, 12, 8, 18));
    });

    test(
      'overwrites the cache with the latest authoritative profile',
      () async {
        await dataSource.writeCachedProfile(dto);
        final newer = GuestProfileDto(
          userId: 'uid-9999',
          guestCode: '9999',
          displayName: 'Guest_9999',
          createdAt: DateTime.utc(2026, 12, 9),
        );

        await dataSource.writeCachedProfile(newer);

        expect(dataSource.readCachedProfile()?.userId, 'uid-9999');
      },
    );

    test('returns null for a corrupted cache entry', () {
      preferences.store[PreferenceKeys.guestProfileCache.name] = '{broken';

      expect(dataSource.readCachedProfile(), isNull);
    });

    test('clears the cached profile', () async {
      await dataSource.writeCachedProfile(dto);

      await dataSource.clearCachedProfile();

      expect(dataSource.readCachedProfile(), isNull);
    });

    test('propagates CacheException when persisting fails', () async {
      preferences.throwOnPut = true;

      await expectLater(
        dataSource.writeCachedProfile(dto),
        throwsA(isA<CacheException>()),
      );
    });
  });
}
