import type { RuleErrorCode } from "../game_rules/types.ts";

/** Canonical backend error codes shared across all Street Bridge Edge Functions. */
export type CoreBackendErrorCode =
  | "VALIDATION_ERROR"
  | "UNAUTHORIZED"
  | "FORBIDDEN"
  | "NOT_FOUND"
  | "PROFILE_CODE_EXHAUSTED"
  | "ALREADY_IN_TABLE"
  | "TABLE_FULL"
  | "TABLE_NOT_WAITING"
  | "TABLE_NOT_FINISHED"
  | "NOT_ENOUGH_PLAYERS"
  | "INVITE_ALREADY_PENDING"
  | "INVITE_NOT_PENDING"
  | "INVITE_EXPIRED"
  | "CANNOT_KICK_HOST"
  | "VERSION_CONFLICT"
  | "MATCH_PAUSED"
  | "MATCH_NOT_PAUSED"
  | "PAUSE_TIMEOUT_NOT_REACHED"
  | "REGISTRATION_REQUIRED"
  | "ANONYMOUS_ACCOUNT"
  | "NICKNAME_INVALID"
  | "NICKNAME_TAKEN"
  | "ALREADY_REGISTERED"
  | "GUEST_TOKEN_INVALID"
  | "GUEST_ALREADY_MERGED"
  | "GUEST_NOT_ANONYMOUS"
  | "INTERNAL_ERROR";

export type RuleBackendErrorCode = `RULE_${RuleErrorCode}`;
export type BackendErrorCode = CoreBackendErrorCode | RuleBackendErrorCode;

/** Structured domain/application error returned inside `Result<T, BackendError>`. */
export interface BackendError {
  readonly code: BackendErrorCode;
  readonly message: string;
  readonly details?: Readonly<Record<string, unknown>>;
  /**
   * Optional wire-formatted `MultiplayerPlayerView` attached on
   * `VERSION_CONFLICT` or `MATCH_PAUSED` so clients can resync immediately.
   */
  readonly currentPlayerView?: unknown;
}

/** Zero-dependency discriminated result union mirroring Flutter's `Either<Failure, T>`. */
export type Result<T, E = BackendError> =
  | { readonly ok: true; readonly value: T }
  | { readonly ok: false; readonly error: E };

export function ok<T>(value: T): Result<T, never> {
  return { ok: true, value };
}

export function err<E = BackendError>(error: E): Result<never, E> {
  return { ok: false, error };
}

export function backendError(
  code: BackendErrorCode,
  message: string,
  options?: {
    readonly details?: Readonly<Record<string, unknown>>;
    readonly currentPlayerView?: unknown;
  },
): BackendError {
  return {
    code,
    message,
    ...(options?.details !== undefined ? { details: options.details } : {}),
    ...(options?.currentPlayerView !== undefined
      ? { currentPlayerView: options.currentPlayerView }
      : {}),
  };
}

/** Wraps a pure rules engine `RuleErrorCode` into a `422` backend error. */
export function ruleErrorToBackendError(
  code: RuleErrorCode,
  message: string,
): BackendError {
  return backendError(`RULE_${code}`, message);
}

const CORE_STATUS_MAP: Readonly<Record<CoreBackendErrorCode, number>> = {
  VALIDATION_ERROR: 400,
  CANNOT_KICK_HOST: 400,
  NICKNAME_INVALID: 400,
  UNAUTHORIZED: 401,
  FORBIDDEN: 403,
  ANONYMOUS_ACCOUNT: 403,
  GUEST_TOKEN_INVALID: 403,
  NOT_FOUND: 404,
  ALREADY_IN_TABLE: 409,
  TABLE_FULL: 409,
  TABLE_NOT_WAITING: 409,
  TABLE_NOT_FINISHED: 409,
  NOT_ENOUGH_PLAYERS: 409,
  INVITE_ALREADY_PENDING: 409,
  INVITE_NOT_PENDING: 409,
  VERSION_CONFLICT: 409,
  MATCH_PAUSED: 409,
  MATCH_NOT_PAUSED: 409,
  PAUSE_TIMEOUT_NOT_REACHED: 409,
  REGISTRATION_REQUIRED: 409,
  NICKNAME_TAKEN: 409,
  ALREADY_REGISTERED: 409,
  GUEST_ALREADY_MERGED: 409,
  GUEST_NOT_ANONYMOUS: 409,
  INVITE_EXPIRED: 410,
  INTERNAL_ERROR: 500,
  PROFILE_CODE_EXHAUSTED: 503,
};

/** Maps every canonical backend error code to its HTTP status code. */
export function getHttpStatusForErrorCode(code: BackendErrorCode): number {
  if (code.startsWith("RULE_")) {
    return 422;
  }
  return CORE_STATUS_MAP[code as CoreBackendErrorCode] ?? 500;
}
