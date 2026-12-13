import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';

part 'account_state.freezed.dart';

enum AccountMode { signIn, register }

enum AccountStatus {
  /// Loading the guest match count before any flow can start.
  preparing,
  idle,
  submitting,

  /// Waiting for the "add N guest matches?" answer (see `importContext`).
  awaitingImportDecision,

  /// Signed in, but the account has no registered nickname yet.
  needsNickname,

  /// Flow finished: re-bootstrap the session through the splash.
  completed,
}

/// Where the guest history import question was raised.
enum ImportPromptContext {
  /// Before creating an email account (Yes = keep the guest UID).
  register,

  /// After signing into an existing email account (Yes = merge).
  signIn,

  /// Before Google / Apple (Yes = link, or merge into an existing account).
  social,
}

enum NicknameCheckStatus { idle, checking, available, taken, invalid, unknown }

/// Single immutable state emitted by `AccountBloc`.
@freezed
abstract class AccountState with _$AccountState {
  const factory AccountState({
    @Default(AccountMode.signIn) AccountMode mode,
    @Default(AccountStatus.preparing) AccountStatus status,
    @Default(0) int guestMatchCount,
    ImportPromptContext? importContext,
    @Default(NicknameCheckStatus.idle) NicknameCheckStatus nicknameCheck,

    /// Matches moved into the account by the import (for the menu toast).
    @Default(0) int importedMatches,
    @Default(false) bool verificationEmailSent,
    @Default(false) bool passwordResetSent,
    Failure? failure,
  }) = _AccountState;
}
