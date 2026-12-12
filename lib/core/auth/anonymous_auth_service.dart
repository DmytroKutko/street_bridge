import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Represents the active MVP guest authentication session.
class AnonymousSession extends Equatable {
  const AnonymousSession({
    required this.uid,
    required this.isAnonymous,
    required this.isPlatformSupported,
  });

  const AnonymousSession.unsupportedPlatform()
    : uid = '',
      isAnonymous = false,
      isPlatformSupported = false;

  final String uid;
  final bool isAnonymous;
  final bool isPlatformSupported;

  bool get isSignedIn => isPlatformSupported && uid.isNotEmpty;

  @override
  List<Object?> get props => [uid, isAnonymous, isPlatformSupported];
}

/// Contract for anonymous player authentication and Firebase JWT retrieval.
abstract interface class AnonymousAuthService {
  /// Returns the currently authenticated UID if signed in, otherwise `null`.
  String? get currentUid;

  /// Resolves the persistent anonymous guest session.
  ///
  /// Reuses the Firebase user persisted by the SDK across launches and only
  /// creates a new anonymous user when none is stored or the stored one is
  /// permanently invalid (deleted, disabled, revoked).
  Future<AnonymousSession> ensureSignedIn();

  /// Returns a valid Firebase ID token for Supabase Third-Party Auth & Edge
  /// Functions, or `null` when unavailable.
  Future<String?> getIdToken({bool forceRefresh = false});
}

/// Firebase Auth implementation of [AnonymousAuthService].
final class FirebaseAnonymousAuthService implements AnonymousAuthService {
  FirebaseAnonymousAuthService({
    FirebaseAuth? firebaseAuth,
    this._restoreTimeout = const Duration(seconds: 5),
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  /// Firebase error codes meaning the persisted user can never be used again,
  /// so a fresh anonymous user must replace it.
  static const Set<String> invalidSessionCodes = {
    'user-not-found',
    'user-disabled',
    'user-token-expired',
    'invalid-user-token',
    'user-mismatch',
    'invalid-credential',
  };

  final FirebaseAuth _firebaseAuth;
  final Duration _restoreTimeout;

  @override
  String? get currentUid => _firebaseAuth.currentUser?.uid;

  @override
  Future<AnonymousSession> ensureSignedIn() async {
    final restored = await _restorePersistedUser();
    if (restored != null && await _isSessionValid(restored)) {
      return _toSession(restored);
    }

    if (restored != null) {
      await _firebaseAuth.signOut();
    }
    final credential = await _firebaseAuth.signInAnonymously();
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase anonymous sign-in returned a null user.');
    }
    return _toSession(user);
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      return Future.value();
    }
    return user.getIdToken(forceRefresh);
  }

  /// Waits for the SDK to restore the persisted user (asynchronous on Web,
  /// where `currentUser` is `null` until persistence has been read).
  Future<User?> _restorePersistedUser() async {
    final current = _firebaseAuth.currentUser;
    if (current != null) {
      return current;
    }
    try {
      return await _firebaseAuth.authStateChanges().first.timeout(
        _restoreTimeout,
      );
    } on Object {
      return _firebaseAuth.currentUser;
    }
  }

  /// Force-refreshes the ID token to prove the stored user still exists.
  ///
  /// Only permanent invalidity codes return `false`; transient failures such as
  /// `network-request-failed` propagate so the identity is never discarded
  /// because of a flaky connection.
  Future<bool> _isSessionValid(User user) async {
    try {
      await user.getIdToken(true);
      return true;
    } on FirebaseAuthException catch (error) {
      if (invalidSessionCodes.contains(error.code)) {
        return false;
      }
      rethrow;
    }
  }

  AnonymousSession _toSession(User user) => AnonymousSession(
    uid: user.uid,
    isAnonymous: user.isAnonymous,
    isPlatformSupported: true,
  );
}

/// Safe fallback for desktop targets (e.g., Linux) without Firebase Auth SDKs.
final class UnsupportedPlatformAuthService implements AnonymousAuthService {
  const UnsupportedPlatformAuthService();

  @override
  String? get currentUid => null;

  @override
  Future<AnonymousSession> ensureSignedIn() async {
    return const AnonymousSession.unsupportedPlatform();
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => null;
}
