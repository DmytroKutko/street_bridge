import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/auth/account_auth_service.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:street_bridge/features/auth/data/datasources/account_remote_data_source.dart';
import 'package:street_bridge/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:street_bridge/features/auth/data/repositories/account_failure_mapper.dart';
import 'package:street_bridge/features/auth/data/repositories/account_info_mapper.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Orchestrates account upgrades: Firebase identity changes go through
/// [AccountAuthService], profile/merge calls through
/// [AccountRemoteDataSource]. The guest's ID token only lives in memory.
@LazySingleton(as: AccountRepository)
final class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(
    this._authService,
    this._remote,
    this._local,
    this._realtime,
    this._tokenProvider,
    this._talker,
  );

  /// Merge outcomes after which the guest token can never succeed again.
  static const Set<String> terminalMergeCodes = {
    AuthFailureCodes.guestAlreadyMerged,
    AuthFailureCodes.guestTokenInvalid,
    'GUEST_NOT_ANONYMOUS',
  };

  final AccountAuthService _authService;
  final AccountRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final RealtimeConnectionService _realtime;
  final RealtimeTokenProvider _tokenProvider;
  final Talker _talker;

  String? _guestIdToken;
  String? _guestUid;
  int _guestMatchCount = 0;

  /// `null` = not asked yet; `true` once the player accepted the import.
  bool? _importConsent;
  bool _pendingDeferredImport = false;

  /// The signed-in account has no registered profile yet.
  bool _awaitingNickname = false;

  @override
  AccountInfo? get currentAccount =>
      accountInfoFromIdentity(_authService.currentIdentity);

  @override
  Future<AccountInfo?> restoreAccount() async {
    try {
      return accountInfoFromIdentity(await _authService.restoreIdentity());
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[AccountRepository] restore failed');
      return currentAccount;
    }
  }

  @override
  Future<Either<Failure, int>> prepareUpgrade() async {
    final identity = _authService.currentIdentity;
    if (identity == null || !identity.isAnonymous) {
      return const Right(0);
    }
    try {
      // Fresh token: the proof must stay valid (~1 h) while the player fills
      // in the form and answers the import question.
      final token = await _authService.getIdToken(forceRefresh: true);
      if (token == null || token.isEmpty) {
        return const Right(0);
      }
      _resetGuestState();
      _guestIdToken = token;
      _guestUid = identity.uid;
      _guestMatchCount = await _remote.fetchHistoryCount();
      return Right(_guestMatchCount);
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'prepareUpgrade');
    }
  }

  @override
  Future<Either<Failure, AccountAuthOutcome>> registerWithEmail({
    required String email,
    required String password,
    required String nickname,
    required bool keepGuestHistory,
  }) async {
    final isGuest = _authService.currentIdentity?.isAnonymous ?? false;
    final link = isGuest && (keepGuestHistory || _guestMatchCount == 0);
    try {
      if (link) {
        await _authService.linkWithEmail(email: email, password: password);
      } else {
        await _authService.createUserWithEmail(
          email: email,
          password: password,
        );
      }
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'registerWithEmail');
    }
    // Linked: history stays on the same UID. Not linked: declined/orphaned.
    _resetGuestState();
    await _resetRealtime();

    final registered = await _registerNickname(nickname);
    _awaitingNickname = registered.isLeft();
    try {
      await _authService.sendEmailVerification();
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[AccountRepository] verify email');
    }
    return Right(
      AccountAuthOutcome(
        needsNickname: _awaitingNickname,
        canOfferGuestImport: false,
      ),
    );
  }

  @override
  Future<Either<Failure, AccountAuthOutcome>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final AuthIdentity identity;
    try {
      identity = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'signInWithEmail');
    }
    await _resetRealtime();
    _awaitingNickname = await _checkNeedsNickname();

    final matchCount = _guestMatchCount;
    final canOffer =
        _guestIdToken != null &&
        identity.uid != _guestUid &&
        matchCount > 0 &&
        _importConsent == null;
    if (!canOffer) {
      _resetGuestState();
    }
    return Right(
      AccountAuthOutcome(
        needsNickname: _awaitingNickname,
        canOfferGuestImport: canOffer,
        guestMatchCount: matchCount,
      ),
    );
  }

  @override
  Future<Either<Failure, AccountAuthOutcome>> signInWithSocial({
    required SocialProvider provider,
    required bool keepGuestHistory,
  }) async {
    final federated = switch (provider) {
      SocialProvider.google => FederatedAuthProvider.google,
      SocialProvider.apple => FederatedAuthProvider.apple,
    };
    final isGuest = _authService.currentIdentity?.isAnonymous ?? false;
    final matchCount = _guestMatchCount;
    var importNeeded = false;
    try {
      if (keepGuestHistory && isGuest) {
        final result = await _authService.linkWithProvider(federated);
        // Signed into an already existing provider account: the consent was
        // given before the provider sheet, so import without asking again.
        importNeeded = !result.linkedToCurrentUser && _guestIdToken != null;
      } else {
        await _authService.signInWithProvider(federated);
      }
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'signInWithSocial');
    }
    if (importNeeded) {
      _importConsent = true;
    } else {
      _resetGuestState();
    }
    await _resetRealtime();
    _awaitingNickname = await _checkNeedsNickname();

    if (importNeeded) {
      if (_awaitingNickname) {
        _pendingDeferredImport = true;
      } else {
        (await _mergeGuest()).match(
          (failure) => _talker.warning(
            '[AccountRepository] automatic guest import failed: $failure',
          ),
          (_) {},
        );
      }
    }
    return Right(
      AccountAuthOutcome(
        needsNickname: _awaitingNickname,
        canOfferGuestImport: false,
        guestMatchCount: matchCount,
      ),
    );
  }

  @override
  Future<Either<Failure, int>> importGuestHistory() async {
    if (_guestIdToken == null) {
      return const Right(0);
    }
    _importConsent = true;
    if (_awaitingNickname) {
      _pendingDeferredImport = true;
      return const Right(0);
    }
    return await _mergeGuest();
  }

  @override
  void discardGuestImport() => _resetGuestState();

  @override
  Future<Either<Failure, GuestProfile>> completeRegistration(
    String nickname,
  ) async {
    final registered = await _registerNickname(nickname);
    if (registered.isLeft()) {
      return registered;
    }
    _awaitingNickname = false;
    if (_pendingDeferredImport) {
      _pendingDeferredImport = false;
      (await _mergeGuest()).match(
        (failure) => _talker.warning(
          '[AccountRepository] deferred guest import failed: $failure',
        ),
        (_) {},
      );
    }
    return registered;
  }

  @override
  Future<Either<Failure, NicknameAvailability>> checkNickname(
    String nickname,
  ) async {
    try {
      return Right((await _remote.checkNickname(nickname)).toEntity());
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'checkNickname');
    }
  }

  @override
  Future<Either<Failure, Unit>> sendPasswordReset(String email) async {
    try {
      await _authService.sendPasswordReset(email);
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'sendPasswordReset');
    }
  }

  @override
  Future<Either<Failure, Unit>> resendEmailVerification() async {
    try {
      await _authService.sendEmailVerification();
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'resendEmailVerification');
    }
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    await _resetRealtime();
    try {
      await _authService.signOut();
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'signOut');
    }
    _resetGuestState();
    _awaitingNickname = false;
    try {
      await _local.clearCachedProfile();
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[AccountRepository] clear cache');
    }
    return const Right(unit);
  }

  /// Force-refreshes the ID token (so `sign_in_provider` is no longer
  /// `anonymous` right after a link) and registers [nickname].
  Future<Either<Failure, GuestProfile>> _registerNickname(
    String nickname,
  ) async {
    try {
      await _authService.getIdToken(forceRefresh: true);
      final dto = await _remote.register(nickname);
      return Right(dto.toEntity());
    } on Object catch (error, stackTrace) {
      return _fail(error, stackTrace, 'register');
    }
  }

  /// `true` when the signed-in account still has to pick a nickname.
  ///
  /// Other failures return `false`: the splash re-bootstrap calls
  /// `/profiles/ensure` again and routes on `REGISTRATION_REQUIRED` itself.
  Future<bool> _checkNeedsNickname() async {
    try {
      final profile = await _remote.ensureProfile();
      return profile.accountType == AccountType.guest;
    } on ServerException catch (error) {
      if (error.code == AuthFailureCodes.registrationRequired) {
        return true;
      }
      _talker.warning('[AccountRepository] ensure after sign-in: $error');
      return false;
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[AccountRepository] ensure failed');
      return false;
    }
  }

  Future<Either<Failure, int>> _mergeGuest() async {
    final token = _guestIdToken;
    if (token == null) {
      return const Right(0);
    }
    try {
      final result = await _remote.mergeGuest(token);
      _resetGuestState();
      return Right(result.movedMatches);
    } on Object catch (error, stackTrace) {
      if (error is ServerException && terminalMergeCodes.contains(error.code)) {
        _resetGuestState();
      }
      return _fail(error, stackTrace, 'mergeGuest');
    }
  }

  /// Identity (or profile) changed: drop presence and the Realtime token so
  /// the next `ensureGuestSession` reconnects as the new account.
  Future<void> _resetRealtime() async {
    try {
      await _realtime.disconnectGlobalSession();
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[AccountRepository] realtime reset');
    }
    _tokenProvider.invalidate();
  }

  void _resetGuestState() {
    _guestIdToken = null;
    _guestUid = null;
    _guestMatchCount = 0;
    _importConsent = null;
    _pendingDeferredImport = false;
  }

  Left<Failure, T> _fail<T>(Object error, StackTrace stackTrace, String op) {
    final failure = mapAccountFailure(error);
    if (failure.code == AuthFailureCodes.cancelled) {
      // Closing the provider sheet is a normal choice, not an error.
      _talker.info('[AccountRepository] $op cancelled by the user');
    } else {
      _talker.handle(error, stackTrace, '[AccountRepository] $op failed');
    }
    return Left(failure);
  }
}
