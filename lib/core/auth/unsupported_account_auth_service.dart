import 'package:street_bridge/core/auth/account_auth_service.dart';

/// Safe fallback for targets without Firebase Auth SDKs (e.g., Linux).
final class UnsupportedPlatformAccountAuthService
    implements AccountAuthService {
  const UnsupportedPlatformAccountAuthService();

  static const AccountAuthException _unsupported = AccountAuthException(
    AccountAuthException.unsupportedPlatform,
    message: 'Accounts are not supported on this platform.',
  );

  @override
  AuthIdentity? get currentIdentity => null;

  @override
  Future<AuthIdentity?> restoreIdentity() async => null;

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => null;

  @override
  Future<AuthIdentity> linkWithEmail({
    required String email,
    required String password,
  }) => Future.error(_unsupported);

  @override
  Future<AuthIdentity> createUserWithEmail({
    required String email,
    required String password,
  }) => Future.error(_unsupported);

  @override
  Future<AuthIdentity> signInWithEmail({
    required String email,
    required String password,
  }) => Future.error(_unsupported);

  @override
  Future<FederatedLinkResult> linkWithProvider(
    FederatedAuthProvider provider,
  ) => Future.error(_unsupported);

  @override
  Future<AuthIdentity> signInWithProvider(FederatedAuthProvider provider) =>
      Future.error(_unsupported);

  @override
  Future<void> sendEmailVerification() => Future.error(_unsupported);

  @override
  Future<void> sendPasswordReset(String email) => Future.error(_unsupported);

  @override
  Future<void> signOut() async {}
}
