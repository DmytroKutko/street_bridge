import 'package:equatable/equatable.dart';

/// Federated identity providers supported by `AccountAuthService`.
enum FederatedAuthProvider { google, apple }

/// SDK-free snapshot of the signed-in Firebase user.
final class AuthIdentity extends Equatable {
  const AuthIdentity({
    required this.uid,
    required this.isAnonymous,
    this.email,
    this.emailVerified = false,
    this.providerIds = const [],
  });

  final String uid;
  final bool isAnonymous;
  final String? email;
  final bool emailVerified;

  /// Linked Firebase provider IDs (`password`, `google.com`, `apple.com`, ...).
  final List<String> providerIds;

  @override
  List<Object?> get props => [
    uid,
    isAnonymous,
    email,
    emailVerified,
    providerIds,
  ];
}

/// Result of linking a federated provider to the current (guest) user.
final class FederatedLinkResult extends Equatable {
  const FederatedLinkResult({
    required this.identity,
    required this.linkedToCurrentUser,
  });

  final AuthIdentity identity;

  /// `false` when the provider account already existed
  /// (`credential-already-in-use`) and the service signed into it instead,
  /// so the identity now has a different UID than the guest.
  final bool linkedToCurrentUser;

  @override
  List<Object?> get props => [identity, linkedToCurrentUser];
}

/// Typed failure thrown by `AccountAuthService`.
///
/// [code] is the raw Firebase Auth error code (`email-already-in-use`,
/// `invalid-credential`, ...) or one of the normalized codes below.
final class AccountAuthException implements Exception {
  const AccountAuthException(this.code, {this.message, this.cause});

  /// The user dismissed the provider sheet / popup.
  static const String cancelled = 'cancelled';

  /// The provider is not configured or not offered on this platform.
  static const String providerUnavailable = 'provider-unavailable';

  /// Firebase Auth is not available on this platform (e.g., Linux).
  static const String unsupportedPlatform = 'unsupported-platform';

  /// The operation needs a signed-in user but there is none.
  static const String noCurrentUser = 'no-current-user';

  final String code;
  final String? message;
  final Object? cause;

  @override
  String toString() => 'AccountAuthException($code${_suffix()})';

  String _suffix() => message == null ? '' : ': $message';
}
