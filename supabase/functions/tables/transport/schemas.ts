import { z } from "zod";
import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../_shared/errors/result.ts";

export const uuidParamSchema = z.string().uuid("Must be a valid UUID.");

export const emptyObjectBodySchema = z.object({}).strict();

export const invitePlayerBodySchema = z.object({
  invitee_user_id: z
    .string()
    .trim()
    .min(1, "invitee_user_id is required.")
    .max(128, "invitee_user_id is too long."),
});

export const respondInviteBodySchema = z.object({
  action: z.enum(["accept", "decline"]),
});

export const kickPlayerBodySchema = z.object({
  target_user_id: z
    .string()
    .trim()
    .min(1, "target_user_id is required.")
    .max(128, "target_user_id is too long."),
});

/** Validates a UUID path parameter and returns a canonical `400 VALIDATION_ERROR`. */
export function parseUuidParam(
  value: string,
  paramName: string,
): Result<string, BackendError> {
  const parsed = uuidParamSchema.safeParse(value);
  if (!parsed.success) {
    return err(
      backendError("VALIDATION_ERROR", `Invalid ${paramName} parameter.`, {
        details: { param: paramName },
      }),
    );
  }
  return ok(parsed.data);
}
