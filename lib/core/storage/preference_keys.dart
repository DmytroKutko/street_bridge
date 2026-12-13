import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_theme.dart';

/// Typed descriptor for a preference persisted via `ReactivePreferences`.
final class PreferenceKey<T> {
  const PreferenceKey({
    required this.name,
    required this.defaultValue,
    this.encode,
    this.decode,
  });

  final String name;
  final T defaultValue;
  final Object Function(T value)? encode;
  final T Function(Object raw)? decode;
}

/// Centralized registry of all reactive preference keys (zero raw keys in features).
abstract final class PreferenceKeys {
  static const PreferenceKey<bool> sfxEnabled = PreferenceKey<bool>(
    name: 'settings_sfx_enabled',
    defaultValue: true,
  );

  static final PreferenceKey<AppThemeMode> themeMode =
      PreferenceKey<AppThemeMode>(
        name: 'settings_theme_mode',
        defaultValue: AppThemeMode.system,
        encode: (mode) => mode.name,
        decode: (raw) => AppThemeMode.values.firstWhere(
          (mode) => mode.name == raw.toString(),
          orElse: () => AppThemeMode.system,
        ),
      );

  /// Manual UI language choice (`system` follows the device locale).
  static final PreferenceKey<AppLanguage> appLanguage =
      PreferenceKey<AppLanguage>(
        name: 'settings_app_language',
        defaultValue: AppLanguage.system,
        encode: (language) => language.name,
        decode: AppLanguage.fromName,
      );

  static const PreferenceKey<String> webHistoryCache = PreferenceKey<String>(
    name: 'web_cached_match_history_json',
    defaultValue: '[]',
  );

  /// JSON snapshot of the last `POST /profiles/ensure` guest profile.
  static const PreferenceKey<String> guestProfileCache = PreferenceKey<String>(
    name: 'auth_cached_guest_profile_json',
    defaultValue: '',
  );

  /// Whether a persisted registered session must be unlocked with
  /// biometrics / device PIN on cold start.
  static const PreferenceKey<bool> biometricUnlockEnabled = PreferenceKey<bool>(
    name: 'auth_biometric_unlock_enabled',
    defaultValue: false,
  );

  /// Whether the one-time biometric opt-in prompt was already shown.
  static const PreferenceKey<bool> biometricOfferShown = PreferenceKey<bool>(
    name: 'auth_biometric_offer_shown',
    defaultValue: false,
  );

  /// Whether the one-time "Playing with bots" lobby notice was already shown.
  static const PreferenceKey<bool> lobbyBotsNoticeShown = PreferenceKey<bool>(
    name: 'lobby_bots_notice_shown',
    defaultValue: false,
  );

  static final Set<String> allowList = {
    sfxEnabled.name,
    themeMode.name,
    appLanguage.name,
    webHistoryCache.name,
    guestProfileCache.name,
    biometricUnlockEnabled.name,
    biometricOfferShown.name,
    lobbyBotsNoticeShown.name,
  };
}
