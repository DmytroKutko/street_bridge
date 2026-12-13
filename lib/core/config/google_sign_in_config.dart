import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Native Google Sign-In client IDs loaded from
/// `--dart-define-from-file=.env.{dev,prod}`.
///
/// Both values are optional: when the one for the running platform is empty,
/// Google sign-in fails gracefully instead of crashing the native SDK. Web
/// uses the Firebase popup flow and needs neither.
class GoogleSignInConfig extends Equatable {
  const GoogleSignInConfig({
    required this.serverClientId,
    required this.iosClientId,
  });

  const GoogleSignInConfig.empty() : serverClientId = '', iosClientId = '';

  factory GoogleSignInConfig.fromEnvironment() {
    return const GoogleSignInConfig(
      serverClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
      iosClientId: String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
    );
  }

  /// Firebase "Web client (auto created)" OAuth client ID, required on Android
  /// so the returned Google ID token is accepted by Firebase Auth.
  final String serverClientId;

  /// iOS OAuth client ID (`CLIENT_ID` of `GoogleService-Info.plist`).
  final String iosClientId;

  /// Whether native Google sign-in is configured for [platform].
  bool isConfiguredFor({
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    if (isWeb) {
      return true;
    }
    return switch (platform) {
      TargetPlatform.android => serverClientId.isNotEmpty,
      TargetPlatform.iOS => iosClientId.isNotEmpty,
      _ => false,
    };
  }

  @override
  List<Object?> get props => [serverClientId, iosClientId];
}
