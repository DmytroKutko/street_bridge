import { z } from "zod";
import { RANKS, SUITS } from "../../_shared/game_rules/index.ts";

export const matchIdParamSchema = z
  .string()
  .uuid("matchId must be a valid UUID.");

const suitSchema = z.enum(SUITS);
const rankSchema = z.enum(RANKS);

export const cardSchema = z.object({
  suit: suitSchema,
  rank: rankSchema,
});

const baseMoveSchema = z.object({
  move_id: z.string().uuid("move_id must be a valid UUID."),
  expected_version: z
    .number()
    .int("expected_version must be an integer.")
    .min(1, "expected_version must be >= 1."),
});

export const playTurnBodySchema = baseMoveSchema.extend({
  cards: z
    .array(cardSchema)
    .min(1, "At least one card must be played in a turn."),
  declared_suit: suitSchema.optional(),
});

export const drawCardBodySchema = baseMoveSchema;

/** Client-paced bot tick: only the state version the client last applied. */
export const botMoveBodySchema = baseMoveSchema.pick({
  expected_version: true,
});

export const passTurnBodySchema = baseMoveSchema;

export const pauseMatchBodySchema = z.object({
  disconnected_user_id: z
    .string()
    .trim()
    .min(1, "disconnected_user_id is required."),
});

export const resumeMatchBodySchema = z.object({});

export const abortMatchBodySchema = z.object({
  reason: z.enum(["user_decision", "disconnect_timeout"]),
});
