import type { Hono } from "@hono/hono";
import type {
  AuthVariables,
  FirebaseAuthGuardOptions,
} from "../../_shared/auth/guard.ts";
import {
  createAuthenticatedFunctionApp,
  parseJsonBody,
} from "../../_shared/http/hono_app.ts";
import { errorJson, okJson } from "../../_shared/http/response.ts";
import {
  serializeActiveMatchSummary,
  serializeMultiplayerPlayerView,
  serializeTableInvite,
  serializeTableLobby,
} from "../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../_shared/realtime/broadcaster.ts";
import type { TableGuestProfile } from "../domain/entities/table.ts";
import type { TableRepository } from "../domain/repositories/table_repository.ts";
import { CancelInviteUseCase } from "../domain/usecases/cancel_invite_use_case.ts";
import { CreateTableUseCase } from "../domain/usecases/create_table_use_case.ts";
import { GetCurrentSessionUseCase } from "../domain/usecases/get_current_session_use_case.ts";
import { InvitePlayerUseCase } from "../domain/usecases/invite_player_use_case.ts";
import { KickPlayerUseCase } from "../domain/usecases/kick_player_use_case.ts";
import { AddBotUseCase } from "../domain/usecases/add_bot_use_case.ts";
import { LeaveOrCloseTableUseCase } from "../domain/usecases/leave_or_close_table_use_case.ts";
import { PlayAgainUseCase } from "../domain/usecases/play_again_use_case.ts";
import { RespondInviteUseCase } from "../domain/usecases/respond_invite_use_case.ts";
import { StartMatchUseCase } from "../domain/usecases/start_match_use_case.ts";
import { registerInviteRoutes } from "./invite_routes.ts";
import {
  emptyObjectBodySchema,
  kickPlayerBodySchema,
  parseUuidParam,
} from "./schemas.ts";

export interface TablesAppDependencies {
  readonly repository: TableRepository;
  readonly broadcaster: RealtimeBroadcaster;
  readonly authOptions: FirebaseAuthGuardOptions;
  readonly now?: () => Date;
  readonly generateSeed?: () => number;
  readonly generateSecret?: () => string;
}

function serializeGuestProfile(
  profile: TableGuestProfile,
): Record<string, unknown> {
  return {
    user_id: profile.userId,
    guest_code: profile.guestCode,
    display_name: profile.displayName,
    created_at: profile.createdAt,
  };
}

/** Builds the Hono HTTP router for all 11 `/functions/v1/tables` endpoints. */
export function createTablesApp(
  deps: TablesAppDependencies,
): Hono<{ Variables: AuthVariables }> {
  const app = createAuthenticatedFunctionApp(deps.authOptions);
  const now = deps.now ?? (() => new Date());

  const createTable = new CreateTableUseCase(deps.repository, now);
  const getCurrent = new GetCurrentSessionUseCase(deps.repository, now);
  const kickPlayer = new KickPlayerUseCase(
    deps.repository,
    deps.broadcaster,
    now,
  );
  const addBot = new AddBotUseCase(deps.repository, deps.broadcaster, now);
  const startMatch = new StartMatchUseCase({
    repository: deps.repository,
    broadcaster: deps.broadcaster,
    now,
    generateSeed: deps.generateSeed,
    generateSecret: deps.generateSecret,
  });
  const playAgain = new PlayAgainUseCase({
    repository: deps.repository,
    broadcaster: deps.broadcaster,
    now,
    generateSeed: deps.generateSeed,
    generateSecret: deps.generateSecret,
  });
  const leaveOrClose = new LeaveOrCloseTableUseCase(
    deps.repository,
    deps.broadcaster,
    now,
  );

  app.post("/", async (c) => {
    const bodyRes = await parseJsonBody(c.req.raw, emptyObjectBodySchema, {
      allowEmpty: true,
    });
    if (!bodyRes.ok) return errorJson(bodyRes.error);
    const result = await createTable.execute(c.get("authUser").uid);
    if (!result.ok) return errorJson(result.error);
    return okJson({ lobby: serializeTableLobby(result.value) }, 201);
  });

  app.get("/current", async (c) => {
    const result = await getCurrent.execute(c.get("authUser").uid);
    if (!result.ok) return errorJson(result.error);
    const ctx = result.value;
    return okJson({
      profile: serializeGuestProfile(ctx.profile),
      active_table: ctx.activeTable
        ? serializeTableLobby(ctx.activeTable)
        : null,
      active_match: ctx.activeMatch
        ? serializeActiveMatchSummary(ctx.activeMatch)
        : null,
      pending_invites: ctx.pendingInvites.map(serializeTableInvite),
    });
  });

  registerInviteRoutes(app, {
    invitePlayer: new InvitePlayerUseCase(
      deps.repository,
      deps.broadcaster,
      now,
    ),
    cancelInvite: new CancelInviteUseCase(
      deps.repository,
      deps.broadcaster,
      now,
    ),
    respondInvite: new RespondInviteUseCase(
      deps.repository,
      deps.broadcaster,
      now,
    ),
  });

  app.post("/:tableId/kick", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) return errorJson(tableIdRes.error);
    const bodyRes = await parseJsonBody(c.req.raw, kickPlayerBodySchema);
    if (!bodyRes.ok) return errorJson(bodyRes.error);
    const result = await kickPlayer.execute({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
      targetUserId: bodyRes.value.target_user_id,
    });
    if (!result.ok) return errorJson(result.error);
    return okJson({ lobby: serializeTableLobby(result.value) });
  });

  // Host-only: seat a server bot (no body). Bots are removed via `/kick`.
  app.post("/:tableId/bots", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) return errorJson(tableIdRes.error);
    const result = await addBot.execute({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!result.ok) return errorJson(result.error);
    return okJson({ lobby: serializeTableLobby(result.value) });
  });

  app.post("/:tableId/start", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) return errorJson(tableIdRes.error);
    const bodyRes = await parseJsonBody(c.req.raw, emptyObjectBodySchema, {
      allowEmpty: true,
    });
    if (!bodyRes.ok) return errorJson(bodyRes.error);
    const result = await startMatch.execute({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!result.ok) return errorJson(result.error);
    return okJson(
      {
        lobby: serializeTableLobby(result.value.lobby),
        player_view: serializeMultiplayerPlayerView(result.value.playerView),
      },
      201,
    );
  });

  app.post("/:tableId/play-again", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) return errorJson(tableIdRes.error);
    const bodyRes = await parseJsonBody(c.req.raw, emptyObjectBodySchema, {
      allowEmpty: true,
    });
    if (!bodyRes.ok) return errorJson(bodyRes.error);
    const result = await playAgain.execute({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!result.ok) return errorJson(result.error);
    return okJson(
      {
        lobby: serializeTableLobby(result.value.lobby),
        player_view: serializeMultiplayerPlayerView(result.value.playerView),
      },
      201,
    );
  });

  app.post("/:tableId/leave", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) return errorJson(tableIdRes.error);
    const bodyRes = await parseJsonBody(c.req.raw, emptyObjectBodySchema, {
      allowEmpty: true,
    });
    if (!bodyRes.ok) return errorJson(bodyRes.error);
    const result = await leaveOrClose.leave({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!result.ok) return errorJson(result.error);
    return okJson({ outcome: result.value.outcome });
  });

  app.post("/:tableId/close", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) return errorJson(tableIdRes.error);
    const bodyRes = await parseJsonBody(c.req.raw, emptyObjectBodySchema, {
      allowEmpty: true,
    });
    if (!bodyRes.ok) return errorJson(bodyRes.error);
    const result = await leaveOrClose.close({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!result.ok) return errorJson(result.error);
    return okJson({
      table_id: result.value.tableId,
      status: result.value.status,
    });
  });

  return app;
}
