import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/config/google_sign_in_config.dart';

export 'package:street_bridge/core/auth/account_auth_models.dart';
export 'package:street_bridge/core/auth/unsupported_account_auth_service.dart';

/// Registered-account operations on top of the Firebase identity (email +
/// password, Google, Apple), hiding every Firebase / Google SDK type.
///
/// Throws [AccountAuthException] for every failure.
abstract interface class AccountAuthService {
  /// Snapshot of the current Firebase user, or `null` when signed out.
  AuthIdentity? get currentIdentity;

  /// Waits for the SDK to restore the persisted user (async on Web).
  Future<AuthIdentity?> restoreIdentity();

  Future<String?> getIdToken({bool forceRefresh = false});

  /// Upgrades the current anonymous user in place (same UID).
  Future<AuthIdentity> linkWithEmail({
    required String email,
    required String password,
  });

  /// Creates and signs into a brand-new email user (new UID).
  Future<AuthIdentity> createUserWithEmail({
    required String email,
    required String password,
  });

  Future<AuthIdentity> signInWithEmail({
    required String email,
    required String password,
  });

  /// Links [provider] to the current user; when the provider account already
  /// exists, signs into it instead ([FederatedLinkResult.linkedToCurrentUser]
  /// is then `false`).
  Future<FederatedLinkResult> linkWithProvider(FederatedAuthProvider provider);

  Future<AuthIdentity> signInWithProvider(FederatedAuthProvider provider);

  Future<void> sendEmailVerification();

  Future<void> sendPasswordReset(String email);

  /// Signs out of Firebase and of the native Google session.
  Future<void> signOut();
}

/// Firebase Auth + `google_sign_in` 7.x implementation of
/// [AccountAuthService].
final class FirebaseAccountAuthService implements AccountAuthService {
  FirebaseAccountAuthService({
    required this._googleConfig,
    FirebaseAuth? firebaseAuth,
    this._googleSignIn,
    bool? isWeb,
    TargetPlatform? platform,
    this._restoreTimeout = const Duration(seconds: 5),
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _isWeb = isWeb ?? kIsWeb,
       _platform = platform ?? defaultTargetPlatform;

  /// Firebase codes meaning the user dismissed the provider UI.
  static const Set<String> cancelledCodes = {
    'web-context-cancelled',
    'web-context-canceled',
    'popup-closed-by-user',
    'cancelled-popup-request',
    'canceled',
    'cancelled',
  };

  final GoogleSignInConfig _googleConfig;
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn? _googleSignIn;
  final bool _isWeb;
  final TargetPlatform _platform;
  final Duration _restoreTimeout;

  Future<void>? _googleInit;

  GoogleSignIn get _google => _googleSignIn ?? GoogleSignIn.instance;

  bool get _usesNativeGoogle =>
      !_isWeb &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  @override
  AuthIdentity? get currentIdentity => _toIdentity(_firebaseAuth.currentUser);

  @override
  Future<AuthIdentity?> restoreIdentity() async {
    final current = _firebaseAuth.currentUser;
    if (current != null) {
      return _toIdentity(current);
    }
    try {
      final user = await _firebaseAuth.authStateChanges().first.timeout(
        _restoreTimeout,
      );
      return _toIdentity(user);
    } on Object {
      return _toIdentity(_firebaseAuth.currentUser);
    }
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) {
    return _guard(() async {
      return await _firebaseAuth.currentUser?.getIdToken(forceRefresh);
    });
  }

  @override
  Future<AuthIdentity> linkWithEmail({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      final result = await _requireUser().linkWithCredential(credential);
      return _identityOf(result);
    });
  }

  @override
  Future<AuthIdentity> createUserWithEmail({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final result = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _identityOf(result);
    });
  }

  @override
  Future<AuthIdentity> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final result = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _identityOf(result);
    });
  }

  @override
  Future<FederatedLinkResult> linkWithProvider(FederatedAuthProvider provider) {
    return _guard(() async {
      _ensureSupported(provider);
      final user = _requireUser();
      AuthCredential? nativeCredential;
      try {
        final UserCredential result;
        if (provider == FederatedAuthProvider.google && _usesNativeGoogle) {
          nativeCredential = await _googleCredential();
          result = await user.linkWithCredential(nativeCredential);
        } else if (_isWeb) {
          result = await user.linkWithPopup(_providerFor(provider));
        } else {
          result = await user.linkWithProvider(_providerFor(provider));
        }
        return FederatedLinkResult(
          identity: _identityOf(result),
          linkedToCurrentUser: true,
        );
      } on FirebaseAuthException catch (error) {
        if (error.code != 'credential-already-in-use') {
          rethrow;
        }
        // The provider account already exists: switch to it so the caller
        // can merge the guest history into it.
        final existing = error.credential ?? nativeCredential;
        final identity = existing != null
            ? _identityOf(await _firebaseAuth.signInWithCredential(existing))
            : await _signInWithProviderFlow(provider);
        return FederatedLinkResult(
          identity: identity,
          linkedToCurrentUser: false,
        );
      }
    });
  }

  @override
  Future<AuthIdentity> signInWithProvider(FederatedAuthProvider provider) {
    return _guard(() => _signInWithProviderFlow(provider));
  }

  @override
  Future<void> sendEmailVerification() {
    return _guard(() => _requireUser().sendEmailVerification());
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _guard(() => _firebaseAuth.sendPasswordResetEmail(email: email));
  }

  @override
  Future<void> signOut() {
    return _guard(() async {
      if (_usesNativeGoogle && _googleInit != null) {
        try {
          await _google.signOut();
        } on Object {
          // A stale native Google session must never block the logout.
        }
      }
      await _firebaseAuth.signOut();
    });
  }

  Future<AuthIdentity> _signInWithProviderFlow(
    FederatedAuthProvider provider,
  ) async {
    _ensureSupported(provider);
    final UserCredential result;
    if (provider == FederatedAuthProvider.google && _usesNativeGoogle) {
      result = await _firebaseAuth.signInWithCredential(
        await _googleCredential(),
      );
    } else if (_isWeb) {
      result = await _firebaseAuth.signInWithPopup(_providerFor(provider));
    } else {
      result = await _firebaseAuth.signInWithProvider(_providerFor(provider));
    }
    return _identityOf(result);
  }

  Future<AuthCredential> _googleCredential() async {
    if (!_googleConfig.isConfiguredFor(isWeb: _isWeb, platform: _platform)) {
      throw const AccountAuthException(
        AccountAuthException.providerUnavailable,
        message: 'Google Sign-In client ID is not configured.',
      );
    }
    try {
      await _initializeGoogle();
      final account = await _google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AccountAuthException(
          AccountAuthException.providerUnavailable,
          message: 'Google returned no ID token.',
        );
      }
      return GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException catch (error) {
      throw AccountAuthException(
        switch (error.code) {
          GoogleSignInExceptionCode.canceled ||
          GoogleSignInExceptionCode.interrupted =>
            AccountAuthException.cancelled,
          GoogleSignInExceptionCode.clientConfigurationError ||
          GoogleSignInExceptionCode.providerConfigurationError ||
          GoogleSignInExceptionCode.uiUnavailable =>
            AccountAuthException.providerUnavailable,
          _ => 'google-sign-in-failed',
        },
        message: error.description,
        cause: error,
      );
    }
  }

  /// google_sign_in 7.x must be initialized exactly once per process; a
  /// failed attempt is forgotten so the next tap can retry.
  Future<void> _initializeGoogle() async {
    final pending = _googleInit ??= _google.initialize(
      clientId: _platform == TargetPlatform.iOS
          ? _googleConfig.iosClientId
          : null,
      serverClientId: _platform == TargetPlatform.android
          ? _googleConfig.serverClientId
          : null,
    );
    try {
      await pending;
    } on Object {
      _googleInit = null;
      rethrow;
    }
  }

  /// Sign in with Apple is offered on iOS only; the UI hides it elsewhere.
  void _ensureSupported(FederatedAuthProvider provider) {
    if (provider == FederatedAuthProvider.apple &&
        (_isWeb || _platform != TargetPlatform.iOS)) {
      throw const AccountAuthException(
        AccountAuthException.providerUnavailable,
        message: 'Sign in with Apple is available on iOS only.',
      );
    }
  }

  AuthProvider _providerFor(FederatedAuthProvider provider) {
    return switch (provider) {
      FederatedAuthProvider.google => GoogleAuthProvider(),
      FederatedAuthProvider.apple => AppleAuthProvider()..addScope('email'),
    };
  }

  User _requireUser() {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AccountAuthException(AccountAuthException.noCurrentUser);
    }
    return user;
  }

  AuthIdentity _identityOf(UserCredential credential) {
    final identity = _toIdentity(credential.user ?? _firebaseAuth.currentUser);
    if (identity == null) {
      throw const AccountAuthException(AccountAuthException.noCurrentUser);
    }
    return identity;
  }

  /// Normalizes SDK errors into [AccountAuthException].
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AccountAuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AccountAuthException(
        cancelledCodes.contains(error.code)
            ? AccountAuthException.cancelled
            : error.code,
        message: error.message,
        cause: error,
      );
    }
  }

  static AuthIdentity? _toIdentity(User? user) {
    if (user == null) {
      return null;
    }
    return AuthIdentity(
      uid: user.uid,
      isAnonymous: user.isAnonymous,
      email: user.email,
      emailVerified: user.emailVerified,
      providerIds: [for (final info in user.providerData) info.providerId],
    );
  }
}
