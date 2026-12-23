import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/analytics/auth_analytics.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';
import 'package:street_bridge/features/auth/domain/usecases/ensure_guest_session_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_account_info_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/is_biometric_unlock_required_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/mark_biometric_offer_shown_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/set_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/should_offer_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/unlock_with_biometrics_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_state.dart';

/// Orchestrates the cold-start session bootstrap: biometric unlock of a
/// persisted registered session, profile ensure, nickname requirement, and
/// the one-time biometric opt-in offer.
///
/// Every successful account flow (register, sign in, sign out) navigates back
/// to the splash so this single bootstrap reconnects the new identity.
@injectable
final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(
    this._ensureGuestSession,
    this._getCachedGuestProfile,
    this._getAccountInfo,
    this._isBiometricUnlockRequired,
    this._unlockWithBiometrics,
    this._shouldOfferBiometricUnlock,
    this._markBiometricOfferShown,
    this._setBiometricUnlock,
    this._signOut,
    this._analytics,
  ) : super(const AuthState()) {
    on<BootstrapSessionRequested>(
      _onBootstrapSessionRequested,
      transformer: droppable(),
    );
    on<BiometricUnlockRequested>(
      _onBiometricUnlockRequested,
      transformer: droppable(),
    );
    on<LockedSignOutRequested>(
      _onLockedSignOutRequested,
      transformer: droppable(),
    );
    on<BiometricOfferDecided>(
      _onBiometricOfferDecided,
      transformer: droppable(),
    );
  }

  final EnsureGuestSessionUseCase _ensureGuestSession;
  final GetCachedGuestProfileUseCase _getCachedGuestProfile;
  final GetAccountInfoUseCase _getAccountInfo;
  final IsBiometricUnlockRequiredUseCase _isBiometricUnlockRequired;
  final UnlockWithBiometricsUseCase _unlockWithBiometrics;
  final ShouldOfferBiometricUnlockUseCase _shouldOfferBiometricUnlock;
  final MarkBiometricOfferShownUseCase _markBiometricOfferShown;
  final SetBiometricUnlockUseCase _setBiometricUnlock;
  final SignOutUseCase _signOut;
  final AuthAnalytics _analytics;

  Future<void> _onBootstrapSessionRequested(
    BootstrapSessionRequested event,
    Emitter<AuthState> emit,
  ) async {
    final cached = _getCachedGuestProfile(const NoParams())
        .getOrElse((_) => null);
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        profile: state.profile ?? cached,
        failure: null,
      ),
    );

    final lockRequired = (await _isBiometricUnlockRequired(const NoParams()))
        .getOrElse((_) => false);
    if (lockRequired) {
      emit(state.copyWith(status: AuthStatus.locked));
      if (!await _unlock(event.unlockReason)) {
        return;
      }
    }
    await _ensureSession(emit);
  }

  Future<void> _onBiometricUnlockRequested(
    BiometricUnlockRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status != AuthStatus.locked) return;
    if (await _unlock(event.reason)) {
      emit(state.copyWith(status: AuthStatus.loading));
      await _ensureSession(emit);
    }
  }

  Future<void> _onLockedSignOutRequested(
    LockedSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(status: AuthStatus.loading, profile: null, failure: null),
    );
    final result = await _signOut(const NoParams());
    if (result.isLeft()) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          failure: result.getLeft().toNullable(),
        ),
      );
      return;
    }
    await _ensureSession(emit);
  }

  Future<void> _onBiometricOfferDecided(
    BiometricOfferDecided event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status != AuthStatus.offerBiometrics) return;
    await _markBiometricOfferShown(const NoParams());
    if (!event.enable) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          biometricDeclined: true,
        ),
      );
      return;
    }
    final result = await _setBiometricUnlock(
      SetBiometricUnlockParams(enabled: true, reason: event.reason),
    );
    emit(
      state.copyWith(
        status: AuthStatus.authenticated,
        biometricEnableFailed: result.isLeft(),
      ),
    );
  }

  Future<bool> _unlock(String reason) async {
    final result = await _unlockWithBiometrics(
      UnlockWithBiometricsParams(reason: reason),
    );
    return result.getOrElse((_) => false);
  }

  Future<void> _ensureSession(Emitter<AuthState> emit) async {
    final result = await _ensureGuestSession(const NoParams());
    final failure = result.getLeft().toNullable();
    if (failure != null) {
      emit(
        failure.code == AuthFailureCodes.registrationRequired
            ? state.copyWith(status: AuthStatus.needsNickname, failure: null)
            : state.copyWith(status: AuthStatus.failure, failure: failure),
      );
      return;
    }

    final profile = result.getRight().toNullable()!;
    final account = _getAccountInfo(const NoParams()).getOrElse((_) => null);
    if (account?.isAnonymous ?? false) {
      _analytics.guestSessionStarted(userId: profile.userId);
    }
    // A guest UID upgraded via `linkWithCredential` keeps its `Guest_XXXX`
    // profile until the nickname is registered.
    if (account != null && !account.isAnonymous && !profile.isRegistered) {
      emit(
        state.copyWith(
          status: AuthStatus.needsNickname,
          profile: profile,
          failure: null,
        ),
      );
      return;
    }

    final offer = (await _shouldOfferBiometricUnlock(const NoParams()))
        .getOrElse((_) => false);
    emit(
      state.copyWith(
        status: offer ? AuthStatus.offerBiometrics : AuthStatus.authenticated,
        profile: profile,
        failure: null,
      ),
    );
  }
}
