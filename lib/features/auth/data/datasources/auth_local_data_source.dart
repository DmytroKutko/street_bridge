import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';

/// Device-local cache of the last guest profile returned by
/// `POST /profiles/ensure`, used only for an instant nickname before the
/// authoritative response arrives.
abstract interface class AuthLocalDataSource {
  /// Returns the cached profile, or `null` when absent or unreadable.
  GuestProfileDto? readCachedProfile();

  Future<void> writeCachedProfile(GuestProfileDto profile);

  Future<void> clearCachedProfile();
}

@LazySingleton(as: AuthLocalDataSource)
final class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  const AuthLocalDataSourceImpl(this._preferences);

  final ReactivePreferences _preferences;

  @override
  GuestProfileDto? readCachedProfile() {
    final raw = _preferences.get(PreferenceKeys.guestProfileCache);
    if (raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return GuestProfileDto.fromJson(decoded);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeCachedProfile(GuestProfileDto profile) async {
    try {
      await _preferences.put(
        PreferenceKeys.guestProfileCache,
        jsonEncode(profile.toJson()),
      );
    } on CacheException {
      rethrow;
    } on Object catch (error) {
      throw CacheException('Failed to cache guest profile.', cause: error);
    }
  }

  @override
  Future<void> clearCachedProfile() {
    return _preferences.delete(PreferenceKeys.guestProfileCache);
  }
}
