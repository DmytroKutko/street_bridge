import { z } from "zod";
import {
  type BackendError,
  backendError,
} from "../../_shared/errors/result.ts";

/** `POST /ensure` and `POST /realtime-token` accept only an empty object. */
export const emptyBodySchema = z.object({});

export const searchQuerySchema = z.object({
  digits: z
    .string()
    .regex(/^[0-9]{0,4}$/, "digits must be 0 to 4 digits.")
    .default(""),
  limit: z
    .string()
    .default("20")
    .pipe(
      z
        .string()
        .regex(/^[0-9]+$/, "limit must be an integer between 1 and 50.")
        .transform((value) => Number.parseInt(value, 10))
        .pipe(z.number().int().min(1).max(50)),
    ),
});

export const historyQuerySchema = z.object({
  limit: z
    .string()
    .default("50")
    .pipe(
      z
        .string()
        .regex(/^[0-9]+$/, "limit must be an integer between 1 and 100.")
        .transform((value) => Number.parseInt(value, 10))
        .pipe(z.number().int().min(1).max(100)),
    ),
});

// Format rules (length, charset, reserved prefixes) live in the domain
// nickname helper so an invalid name maps to `NICKNAME_INVALID`, not a 400.
// The cap here only bounds the payload size.
const rawNicknameSchema = z
  .string({ required_error: "display_name is required." })
  .max(64, "display_name must be at most 64 characters.");

export const nicknameQuerySchema = z.object({
  display_name: rawNicknameSchema,
});

export const registerBodySchema = z.object({
  display_name: rawNicknameSchema.transform((value) => value.trim()),
});

/** Firebase ID tokens are ~1 KB; the cap rejects abuse without parsing it. */
export const mergeGuestBodySchema = z.object({
  guest_id_token: z
    .string({ required_error: "guest_id_token is required." })
    .trim()
    .min(1, "guest_id_token must not be empty.")
    .max(4096, "guest_id_token must be at most 4096 characters."),
});

/** Builds the `VALIDATION_ERROR` envelope for a failed query-string parse. */
export function queryValidationError(
  message: string,
  error: z.ZodError,
): BackendError {
  return backendError("VALIDATION_ERROR", message, {
    details: {
      issues: error.issues.map((issue) => ({
        path: issue.path.join("."),
        message: issue.message,
      })),
    },
  });
}
