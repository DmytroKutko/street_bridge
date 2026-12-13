import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_account_info_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_biometric_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/resend_email_verification_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/set_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/watch_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_event.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_state.dart';

/// Options → Account: identity summary, email verification resend, biometric
/// unlock toggle, and logout back to a new anonymous guest.
@injectable
final class AccountSettingsBloc
    extends Bloc<AccountSettingsEvent, AccountSettingsState> {
  AccountSettingsBloc(
    this._getAccountInfo,
    this._getCachedProfile,
    this._getBiometricAvailability,
    this._watchBiometricUnlock,
    this._setBiometricUnlock,
    this._resendEmailVerification,
    this._signOut,
  ) : super(const AccountSettingsState()) {
    on<AccountSettingsStarted>(_onStarted, transformer: restartable());
    on<BiometricUnlockToggled>(_onBiometricToggled, transformer: droppable());
    on<VerificationEmailResendRequested>(
      _onResendVerification,
      transformer: droppable(),
    );
    on<LogoutConfirmationToggled>(
      (event, emit) => emit(state.copyWith(isLogoutConfirmOpen: event.isOpen)),
    );
    on<LogoutConfirmed>(_onLogoutConfirmed, transformer: droppable());
  }

  final GetAccountInfoUseCase _getAccountInfo;
  final GetCachedGuestProfileUseCase _getCachedProfile;
  final GetBiometricAvailabilityUseCase _getBiometricAvailability;
  final WatchBiometricUnlockUseCase _watchBiometricUnlock;
  final SetBiometricUnlockUseCase _setBiometricUnlock;
  final ResendEmailVerificationUseCase _resendEmailVerification;
  final SignOutUseCase _signOut;

  Future<void> _onStarted(
    AccountSettingsStarted event,
    Emitter<AccountSettingsState> emit,
  ) async {
    final available = (await _getBiometricAvailability(const NoParams()))
        .getOrElse((_) => false);
    emit(
      state.copyWith(
        status: AccountSettingsStatus.ready,
        account: _getAccountInfo(const NoParams()).getOrElse((_) => null),
        profile: _getCachedProfile(const NoParams()).getOrElse((_) => null),
        biometricAvailable: available,
      ),
    );
    await emit.forEach<Either<Failure, bool>>(
      _watchBiometricUnlock(const NoParams()),
      onData: (result) => result.fold(
        (_) => state,
        (enabled) => state.copyWith(biometricEnabled: enabled),
      ),
    );
  }

  Future<void> _onBiometricToggled(
    BiometricUnlockToggled event,
    Emitter<AccountSettingsState> emit,
  ) async {
    if (state.failure != null) emit(state.copyWith(failure: null));
    final result = await _setBiometricUnlock(
      SetBiometricUnlockParams(enabled: event.enabled, reason: event.reason),
    );
    // The toggle itself follows the persisted value via the watch stream.
    result.fold((failure) => emit(state.copyWith(failure: failure)), (_) {});
  }

  Future<void> _onResendVerification(
    VerificationEmailResendRequested event,
    Emitter<AccountSettingsState> emit,
  ) async {
    final result = await _resendEmailVerification(const NoParams());
    emit(
      result.fold(
        (failure) => state.copyWith(failure: failure),
        (_) => state.copyWith(verificationSent: true, failure: null),
      ),
    );
  }

  Future<void> _onLogoutConfirmed(
    LogoutConfirmed event,
    Emitter<AccountSettingsState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AccountSettingsStatus.signingOut,
        isLogoutConfirmOpen: false,
        failure: null,
      ),
    );
    final result = await _signOut(const NoParams());
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: AccountSettingsStatus.ready,
          failure: failure,
        ),
        (_) => state.copyWith(status: AccountSettingsStatus.signedOut),
      ),
    );
  }
}
