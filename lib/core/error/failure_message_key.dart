import 'package:street_bridge/core/error/failures.dart';

/// Translation key of the user-facing text for [failure].
///
/// The backend stays English-only: clients localize by the canonical error
/// `code` (`TABLE_FULL`, `RULE_ILLEGAL_SEQUENCE`, …) and never show the raw
/// backend `message`. Unknown codes fall back to `common.errors.generic`.
String failureMessageKey(Failure? failure) {
  return switch (failure) {
    null => FailureMessageKeys.generic,
    NetworkFailure() => 'common.errors.network',
    UnsupportedPlatformFailure() => 'common.errors.unsupported_platform',
    _ => failureCodeMessageKey(failure.code),
  };
}

/// Translation key for a canonical backend / rules error [code].
String failureCodeMessageKey(String? code) {
  if (code == null) return FailureMessageKeys.generic;
  // The backend prefixes rules errors with `RULE_`; local rules checks do not.
  final ruleCode = code.startsWith('RULE_') ? code.substring(5) : code;
  if (FailureMessageKeys.ruleCodes.contains(ruleCode)) {
    return 'common.errors.rules.${ruleCode.toLowerCase()}';
  }
  final aliased = FailureMessageKeys.aliases[code];
  if (aliased != null) return aliased;
  if (FailureMessageKeys.backendCodes.contains(code)) {
    return 'common.errors.codes.${code.toLowerCase()}';
  }
  return FailureMessageKeys.generic;
}

/// Error codes that own a translated message (see `common.errors.*`).
abstract final class FailureMessageKeys {
  static const String generic = 'common.errors.generic';

  /// Codes reusing an existing, more specific translation.
  static const Map<String, String> aliases = {
    'NETWORK_ERROR': 'common.errors.network',
    'UNSUPPORTED_PLATFORM': 'common.errors.unsupported_platform',
    'NICKNAME_INVALID': 'account.errors.nickname_invalid',
    'NICKNAME_TAKEN': 'account.errors.nickname_taken',
    'INVITE_EXPIRED': 'invite.expired',
  };

  /// Core backend codes translated under `common.errors.codes.<code>`.
  static const Set<String> backendCodes = {
    'VALIDATION_ERROR',
    'UNAUTHORIZED',
    'FORBIDDEN',
    'NOT_FOUND',
    'PROFILE_CODE_EXHAUSTED',
    'ALREADY_IN_TABLE',
    'TABLE_FULL',
    'TABLE_NOT_WAITING',
    'TABLE_NOT_FINISHED',
    'NOT_ENOUGH_PLAYERS',
    'INVITE_ALREADY_PENDING',
    'INVITE_NOT_PENDING',
    'CANNOT_KICK_HOST',
    'VERSION_CONFLICT',
    'MATCH_PAUSED',
    'MATCH_NOT_PAUSED',
    'PAUSE_TIMEOUT_NOT_REACHED',
    'REGISTRATION_REQUIRED',
    'ANONYMOUS_ACCOUNT',
    'ALREADY_REGISTERED',
    'GUEST_TOKEN_INVALID',
    'GUEST_ALREADY_MERGED',
    'GUEST_NOT_ANONYMOUS',
  };

  /// Rules engine codes translated under `common.errors.rules.<code>`.
  static const Set<String> ruleCodes = {
    'INVALID_PLAYER_COUNT',
    'INVALID_SEAT',
    'INVALID_SESSION_STATUS',
    'MATCH_NOT_ACTIVE',
    'NOT_ACTIVE_PLAYER',
    'EMPTY_TURN',
    'CARD_NOT_IN_HAND',
    'DUPLICATE_CARD_IN_TURN',
    'ILLEGAL_SEQUENCE',
    'UNCOVERED_SIX',
    'DECLARED_SUIT_REQUIRED',
    'UNEXPECTED_DECLARED_SUIT',
    'ALREADY_DRAWN',
    'MUST_DRAW_BEFORE_PASS',
    'CANNOT_PASS_WITH_UNCOVERED_SIX',
    'ROUND_AWAITING_CONTINUE',
    'ROUND_NOT_AWAITING_CONTINUE',
  };
}
