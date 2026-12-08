import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';

/// Typed synchronous + reactive wrapper over `SharedPreferencesWithCache`.
abstract interface class ReactivePreferences {
  T get<T>(PreferenceKey<T> key);

  Future<void> put<T>(PreferenceKey<T> key, T value);

  Future<void> delete<T>(PreferenceKey<T> key);

  /// Seeded stream emitting the current value immediately, then live updates.
  Stream<T> watch<T>(PreferenceKey<T> key);

  Future<void> dispose();
}

/// Production [ReactivePreferences] backed by [SharedPreferencesWithCache].
final class SharedReactivePreferences implements ReactivePreferences {
  SharedReactivePreferences(this._prefs);

  final SharedPreferencesWithCache _prefs;
  final StreamController<String> _changes =
      StreamController<String>.broadcast();

  static Future<SharedReactivePreferences> create() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: SharedPreferencesWithCacheOptions(
        allowList: PreferenceKeys.allowList,
      ),
    );
    return SharedReactivePreferences(prefs);
  }

  @override
  T get<T>(PreferenceKey<T> key) {
    final raw = _prefs.get(key.name);
    if (raw == null) {
      return key.defaultValue;
    }
    if (key.decode != null) {
      return key.decode!(raw);
    }
    if (raw is T) {
      return raw as T;
    }
    return key.defaultValue;
  }

  @override
  Future<void> put<T>(PreferenceKey<T> key, T value) async {
    try {
      final encoded = key.encode != null ? key.encode!(value) : value as Object;
      if (encoded is bool) {
        await _prefs.setBool(key.name, encoded);
      } else if (encoded is int) {
        await _prefs.setInt(key.name, encoded);
      } else if (encoded is double) {
        await _prefs.setDouble(key.name, encoded);
      } else if (encoded is String) {
        await _prefs.setString(key.name, encoded);
      } else if (encoded is List<String>) {
        await _prefs.setStringList(key.name, encoded);
      } else {
        throw CacheException(
          'Unsupported preference value type: ${encoded.runtimeType}',
        );
      }
      if (!_changes.isClosed) {
        _changes.add(key.name);
      }
    } on CacheException {
      rethrow;
    } on Object catch (error) {
      throw CacheException(
        'Failed to persist preference ${key.name}.',
        cause: error,
      );
    }
  }

  @override
  Future<void> delete<T>(PreferenceKey<T> key) async {
    try {
      await _prefs.remove(key.name);
      if (!_changes.isClosed) {
        _changes.add(key.name);
      }
    } on Object catch (error) {
      throw CacheException(
        'Failed to delete preference ${key.name}.',
        cause: error,
      );
    }
  }

  @override
  Stream<T> watch<T>(PreferenceKey<T> key) {
    return Stream<T>.multi((controller) {
      controller.add(get(key));
      final sub = _changes.stream.listen((changedKey) {
        if (changedKey == key.name) {
          controller.add(get(key));
        }
      });
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> dispose() => _changes.close();
}
