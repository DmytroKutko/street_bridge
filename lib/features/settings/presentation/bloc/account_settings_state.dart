import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

part 'account_settings_state.freezed.dart';

enum AccountSettingsStatus { initial, ready, signingOut, signedOut }

/// Single immutable state emitted by `AccountSettingsBloc`.
@freezed
abstract class AccountSettingsState with _$AccountSettingsState {
  const factory AccountSettingsState({
    @Default(AccountSettingsStatus.initial) AccountSettingsStatus status,
    GuestProfile? profile,
    AccountInfo? account,
    @Default(false) bool biometricAvailable,
    @Default(false) bool biometricEnabled,
    @Default(false) bool verificationSent,
    @Default(false) bool isLogoutConfirmOpen,
    Failure? failure,
  }) = _AccountSettingsState;

  const AccountSettingsState._();

  bool get isRegistered =>
      (account != null && !account!.isAnonymous) &&
      (profile?.isRegistered ?? false);

  bool get needsEmailVerification =>
      account?.method == AccountSignInMethod.password &&
      !(account?.emailVerified ?? true);
}
