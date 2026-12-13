import type { Hono } from "@hono/hono";
import type {
  AuthVariables,
  FirebaseAuthGuardOptions,
} from "../../_shared/auth/guard.ts";
import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../_shared/errors/result.ts";
import {
  createAuthenticatedFunctionApp,
  parseJsonBody,
} from "../../_shared/http/hono_app.ts";
import { errorJson, okJson } from "../../_shared/http/response.ts";
import {
  serializeMatchPauseState,
  serializeMoveReceipt,
  serializeMultiplayerPlayerView,
  serializeTableLobby,
  serializeTurnEvent,
} from "../../_shared/multiplayer/index.ts";
import type { AbortMatchUseCase } from "../domain/usecases/abort_match_use_case.ts";
import type { ContinueRoundUseCase } from "../domain/usecases/continue_round_use_case.ts";
import type { GetMatchStateUseCase } from "../domain/usecases/get_match_state_use_case.ts";
import type { PauseMatchUseCase } from "../domain/usecases/pause_match_use_case.ts";
import type { PlayBotMoveUseCase } from "../domain/usecases/play_bot_move_use_case.ts";
import type { ResumeMatchUseCase } from "../domain/usecases/resume_match_use_case.ts";
import type { SubmitMoveUseCase } from "../domain/usecases/submit_move_use_case.ts";
import {
  abortMatchBodySchema,
  botMoveBodySchema,
  drawCardBodySchema,
  matchIdParamSchema,
  passTurnBodySchema,
  pauseMatchBodySchema,
  playTurnBodySchema,
  resumeMatchBodySchema,
} from "./schemas.ts";

export interface GameAppDependencies {
  readonly authOptions: FirebaseAuthGuardOptions;
  readonly getMatchStateUseCase: GetMatchStateUseCase;
  readonly submitMoveUseCase: SubmitMoveUseCase;
  readonly pauseMatchUseCase: PauseMatchUseCase;
  readonly resumeMatchUseCase: ResumeMatchUseCase;
  readonly abortMatchUseCase: AbortMatchUseCase;
  readonly continueRoundUseCase: ContinueRoundUseCase;
  readonly playBotMoveUseCase: PlayBotMoveUseCase;
}

/** Builds the authenticated Hono app wiring all 9 `/functions/v1/game` routes. */
export function createGameApp(
  deps: GameAppDependencies,
): Hono<{ Variables: AuthVariables }> {
  const app = createAuthenticatedFunctionApp(deps.authOptions);

  app.get("/:matchId/state", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const res = await deps.getMatchStateUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!res.ok) return errorJson(res.error);

    return okJson({
      player_view: serializeMultiplayerPlayerView(res.value.playerView),
    });
  });

  // Seat-based, idempotent round-end confirmation (no body, no move_id).
  app.post("/:matchId/round/continue", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const res = await deps.continueRoundUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      mode: "confirm",
    });
    if (!res.ok) return errorJson(res.error);

    return okJson({
      match_id: res.value.matchId,
      state_version: res.value.stateVersion,
      events: res.value.events.map(serializeTurnEvent),
      player_view: serializeMultiplayerPlayerView(res.value.playerView),
    });
  });

  // Client-paced bot tick: plays at most one bot command (no move_id; OCC on
  // expected_version makes concurrent ticks from several clients harmless).
  app.post("/:matchId/bot-move", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, botMoveBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.playBotMoveUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      expectedVersion: bodyRes.value.expected_version,
    });
    if (!res.ok) return errorJson(res.error);

    return okJson({
      match_id: res.value.matchId,
      advanced: res.value.advanced,
      state_version: res.value.stateVersion,
      events: res.value.events.map(serializeTurnEvent),
      player_view: serializeMultiplayerPlayerView(res.value.playerView),
    });
  });

  app.post("/:matchId/play-turn", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, playTurnBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.submitMoveUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      moveId: bodyRes.value.move_id,
      expectedVersion: bodyRes.value.expected_version,
      command: {
        type: "play_turn",
        cards: bodyRes.value.cards,
        ...(bodyRes.value.declared_suit !== undefined
          ? { declaredSuit: bodyRes.value.declared_suit }
          : {}),
      },
    });
    if (!res.ok) return errorJson(res.error);

    return okJson(serializeMoveReceipt(res.value));
  });

  app.post("/:matchId/draw-card", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, drawCardBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.submitMoveUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      moveId: bodyRes.value.move_id,
      expectedVersion: bodyRes.value.expected_version,
      command: { type: "draw_card" },
    });
    if (!res.ok) return errorJson(res.error);

    return okJson(serializeMoveReceipt(res.value));
  });

  app.post("/:matchId/pass-turn", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, passTurnBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.submitMoveUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      moveId: bodyRes.value.move_id,
      expectedVersion: bodyRes.value.expected_version,
      command: { type: "pass_turn" },
    });
    if (!res.ok) return errorJson(res.error);

    return okJson(serializeMoveReceipt(res.value));
  });

  app.post("/:matchId/pause", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, pauseMatchBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.pauseMatchUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      disconnectedUserId: bodyRes.value.disconnected_user_id,
    });
    if (!res.ok) return errorJson(res.error);

    return okJson({
      match_id: res.value.matchId,
      status: res.value.status,
      pause_state: serializeMatchPauseState(res.value.pauseState),
    });
  });

  app.post("/:matchId/resume", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, resumeMatchBodySchema, {
      allowEmpty: true,
    });
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.resumeMatchUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!res.ok) return errorJson(res.error);

    return okJson({
      resumed: res.value.resumed,
      player_view: serializeMultiplayerPlayerView(res.value.playerView),
    });
  });

  app.post("/:matchId/abort", async (c) => {
    const matchIdRes = validateMatchId(c.req.param("matchId"));
    if (!matchIdRes.ok) return errorJson(matchIdRes.error);

    const bodyRes = await parseJsonBody(c.req.raw, abortMatchBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);

    const res = await deps.abortMatchUseCase.execute({
      matchId: matchIdRes.value,
      callerUserId: c.get("authUser").uid,
      reason: bodyRes.value.reason,
    });
    if (!res.ok) return errorJson(res.error);

    if (res.value.outcome === "table_closed") {
      return okJson({ outcome: "table_closed" });
    }
    return okJson({
      outcome: "aborted_to_lobby",
      lobby: serializeTableLobby(res.value.lobby),
    });
  });

  return app;
}

function validateMatchId(raw: string): Result<string, BackendError> {
  const parsed = matchIdParamSchema.safeParse(raw);
  if (!parsed.success) {
    return err(
      backendError(
        "VALIDATION_ERROR",
        parsed.error.issues[0]?.message ?? "Invalid matchId parameter.",
      ),
    );
  }
  return ok(parsed.data);
}
