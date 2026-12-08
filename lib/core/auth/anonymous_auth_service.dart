import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Represents the active MVP guest authentication session.
class AnonymousSession extends Equatable {
  const AnonymousSession({
    required this.uid,
    required this.displayName,
    required this.isAnonymous,
    required this.isPlatformSupported,
  });

  const AnonymousSession.unsupportedPlatform()
    : uid = '',
      displayName = '',
      isAnonymous = false,
      isPlatformSupported = false;

  final String uid;
  final String displayName;
  final bool isAnonymous;
  final bool isPlatformSupported;

  bool get isSignedIn => isPlatformSupported && uid.isNotEmpty;

  @override
  List<Object?> get props => [
    uid,
    displayName,
    isAnonymous,
    isPlatformSupported,
  ];
}

/// Generates a 4-digit guest display name matching `Guest_XXXX`.
String generateGuestDisplayName([Random? random]) {
  final rng = random ?? Random.secure();
  final suffix = 1000 + rng.nextInt(9000);
  return 'Guest_$suffix';
}

/// Contract for anonymous player authentication and Firebase JWT retrieval.
abstract interface class AnonymousAuthService {
  /// Returns the currently authenticated UID if signed in, otherwise `null`.
  String? get currentUid;

  /// Ensures a guest session exists, reusing an existing anonymous user when
  /// present (used for tests and in-session checks).
  Future<AnonymousSession> ensureSignedIn();

  /// Cold-launch MVP auth rule: signs out any prior anonymous Firebase session
  /// and creates a brand-new anonymous Firebase UID.
  Future<AnonymousSession> signInFreshAnonymous();

  /// Signs out the active anonymous user (called on Main Menu Exit).
  Future<void> signOut();

  /// Returns a valid Firebase ID token for Supabase Third-Party Auth & Edge
  /// Functions, or `null` when unavailable.
  Future<String?> getIdToken({bool forceRefresh = false});
}

/// Firebase Auth implementation of [AnonymousAuthService].
final class FirebaseAnonymousAuthService implements AnonymousAuthService {
  FirebaseAnonymousAuthService({FirebaseAuth? firebaseAuth, this._random})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;
  final Random? _random;

  @override
  String? get currentUid => _firebaseAuth.currentUser?.uid;

  @override
  Future<AnonymousSession> ensureSignedIn() async {
    var user = _firebaseAuth.currentUser;
    if (user == null) {
      final credential = await _firebaseAuth.signInAnonymously();
      user = credential.user;
    }

    if (user == null) {
      throw StateError('Firebase anonymous sign-in returned a null user.');
    }

    var displayName = user.displayName?.trim() ?? '';
    if (displayName.isEmpty) {
      displayName = generateGuestDisplayName(_random);
      await user.updateDisplayName(displayName);
    }

    return AnonymousSession(
      uid: user.uid,
      displayName: displayName,
      isAnonymous: user.isAnonymous,
      isPlatformSupported: true,
    );
  }

  @override
  Future<AnonymousSession> signInFreshAnonymous() async {
    if (_firebaseAuth.currentUser != null) {
      await _firebaseAuth.signOut();
    }
    final credential = await _firebaseAuth.signInAnonymously();
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase anonymous sign-in returned a null user.');
    }

    return AnonymousSession(
      uid: user.uid,
      displayName: user.displayName?.trim() ?? '',
      isAnonymous: user.isAnonymous,
      isPlatformSupported: true,
    );
  }

  @override
  Future<void> signOut() async {
    if (_firebaseAuth.currentUser != null) {
      await _firebaseAuth.signOut();
    }
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      return Future.value();
    }
    return user.getIdToken(forceRefresh);
  }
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
  Future<AnonymousSession> signInFreshAnonymous() async {
    return const AnonymousSession.unsupportedPlatform();
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => null;
}
