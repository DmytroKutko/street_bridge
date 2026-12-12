import type { Hono } from "@hono/hono";
import type { AuthVariables } from "../../_shared/auth/guard.ts";
import { parseJsonBody } from "../../_shared/http/hono_app.ts";
import { errorJson, okJson } from "../../_shared/http/response.ts";
import {
  serializeTableInvite,
  serializeTableLobby,
} from "../../_shared/multiplayer/index.ts";
import type { CancelInviteUseCase } from "../domain/usecases/cancel_invite_use_case.ts";
import type { InvitePlayerUseCase } from "../domain/usecases/invite_player_use_case.ts";
import type { RespondInviteUseCase } from "../domain/usecases/respond_invite_use_case.ts";
import {
  invitePlayerBodySchema,
  parseUuidParam,
  respondInviteBodySchema,
} from "./schemas.ts";

export interface InviteRouteUseCases {
  readonly invitePlayer: InvitePlayerUseCase;
  readonly cancelInvite: CancelInviteUseCase;
  readonly respondInvite: RespondInviteUseCase;
}

/** Registers invite creation, cancellation, and accept/decline routes on `app`. */
export function registerInviteRoutes(
  app: Hono<{ Variables: AuthVariables }>,
  useCases: InviteRouteUseCases,
): void {
  app.post("/invites/:inviteId/respond", async (c) => {
    const inviteIdRes = parseUuidParam(c.req.param("inviteId"), "inviteId");
    if (!inviteIdRes.ok) {
      return errorJson(inviteIdRes.error);
    }
    const bodyRes = await parseJsonBody(c.req.raw, respondInviteBodySchema);
    if (!bodyRes.ok) {
      return errorJson(bodyRes.error);
    }
    const result = await useCases.respondInvite.execute({
      inviteId: inviteIdRes.value,
      callerUserId: c.get("authUser").uid,
      action: bodyRes.value.action,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }
    if (result.value.status === "accepted") {
      return okJson({
        status: "accepted",
        lobby: serializeTableLobby(result.value.lobby),
      });
    }
    return okJson({ status: "declined" });
  });

  app.post("/:tableId/invites", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) {
      return errorJson(tableIdRes.error);
    }
    const bodyRes = await parseJsonBody(c.req.raw, invitePlayerBodySchema);
    if (!bodyRes.ok) {
      return errorJson(bodyRes.error);
    }
    const result = await useCases.invitePlayer.execute({
      tableId: tableIdRes.value,
      callerUserId: c.get("authUser").uid,
      inviteeUserId: bodyRes.value.invitee_user_id,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }
    return okJson(
      {
        invite: serializeTableInvite(result.value.invite),
        lobby: serializeTableLobby(result.value.lobby),
      },
      201,
    );
  });

  app.delete("/:tableId/invites/:inviteId", async (c) => {
    const tableIdRes = parseUuidParam(c.req.param("tableId"), "tableId");
    if (!tableIdRes.ok) {
      return errorJson(tableIdRes.error);
    }
    const inviteIdRes = parseUuidParam(c.req.param("inviteId"), "inviteId");
    if (!inviteIdRes.ok) {
      return errorJson(inviteIdRes.error);
    }
    const result = await useCases.cancelInvite.execute({
      tableId: tableIdRes.value,
      inviteId: inviteIdRes.value,
      callerUserId: c.get("authUser").uid,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }
    return okJson({ lobby: serializeTableLobby(result.value) });
  });
}
