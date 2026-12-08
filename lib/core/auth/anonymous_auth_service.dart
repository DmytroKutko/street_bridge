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
  /// Ensures a guest session exists, creating one via Firebase Anonymous Auth
  /// if no user is currently signed in.
  Future<AnonymousSession> ensureSignedIn();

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
  Future<AnonymousSession> ensureSignedIn() async {
    return const AnonymousSession.unsupportedPlatform();
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => null;
}
