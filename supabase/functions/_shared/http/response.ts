import {
  type BackendError,
  getHttpStatusForErrorCode,
} from "../errors/result.ts";
import { corsHeaders } from "./cors.ts";

/** Standard success JSON envelope (`{ ok: true, data, server_time }`). */
export interface ApiSuccessEnvelope<T> {
  readonly ok: true;
  readonly data: T;
  readonly server_time: string;
}

/** Standard error JSON envelope (`{ ok: false, error, server_time }`). */
export interface ApiErrorEnvelope {
  readonly ok: false;
  readonly error: {
    readonly code: string;
    readonly message: string;
    readonly details?: Readonly<Record<string, unknown>>;
  };
  readonly current_player_view?: unknown;
  readonly server_time: string;
}

/** Builds a standardized `2xx` JSON response with CORS headers and `server_time`. */
export function okJson<T>(
  data: T,
  status = 200,
  nowIso: string = new Date().toISOString(),
): Response {
  const body: ApiSuccessEnvelope<T> = {
    ok: true,
    data,
    server_time: nowIso,
  };
  return Response.json(body, { status, headers: corsHeaders });
}

/** Builds a standardized `4xx`/`5xx` JSON error response with CORS headers. */
export function errorJson(
  error: BackendError,
  nowIso: string = new Date().toISOString(),
): Response {
  const body: ApiErrorEnvelope = {
    ok: false,
    error: {
      code: error.code,
      message: error.message,
      ...(error.details !== undefined ? { details: error.details } : {}),
    },
    ...(error.currentPlayerView !== undefined
      ? { current_player_view: error.currentPlayerView }
      : {}),
    server_time: nowIso,
  };
  return Response.json(body, {
    status: getHttpStatusForErrorCode(error.code),
    headers: corsHeaders,
  });
}
