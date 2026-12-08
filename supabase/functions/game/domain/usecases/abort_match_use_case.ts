import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  type MatchAbortReason,
  serializeTableLobby,
  type TableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import { findActiveSeatedPlayer } from "../entities/match.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

export type AbortRequestReason = "user_decision" | "disconnect_timeout";

export interface AbortMatchInput {
  readonly matchId: string;
  readonly callerUserId: string;
  readonly reason: AbortRequestReason;
}

export type AbortMatchOutput =
  | { readonly outcome: "table_closed" }
  | { readonly outcome: "aborted_to_lobby"; readonly lobby: TableLobby };

/** Aborts a paused match without recording `match_history`, closing or returning to lobby. */
export interface AbortMatchUseCase {
  execute(
    input: AbortMatchInput,
  ): Promise<Result<AbortMatchOutput, BackendError>>;
}

export class AbortMatchUseCaseImpl implements AbortMatchUseCase {
  readonly #repository: GameRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;

  constructor(
    repository: GameRepository,
    broadcaster: RealtimeBroadcaster,
    now: () => Date = () => new Date(),
  ) {
    this.#repository = repository;
    this.#broadcaster = broadcaster;
    this.#now = now;
  }

  async execute(
    input: AbortMatchInput,
  ): Promise<Result<AbortMatchOutput, BackendError>> {
    const contextRes = await this.#repository.loadMatchContext(input.matchId);
    if (!contextRes.ok) {
      return contextRes;
    }
    const context = contextRes.value;
    if (!context) {
      return err(backendError("NOT_FOUND", "Match not found."));
    }

    const caller = findActiveSeatedPlayer(context, input.callerUserId);
    if (!caller) {
      return err(
        backendError(
          "FORBIDDEN",
          "Only active seated participants can abort this match.",
        ),
      );
    }

    const { match } = context;
    if (match.disconnectedUserIds.includes(input.callerUserId)) {
      return err(
        backendError(
          "FORBIDDEN",
          "Disconnected players cannot abort a paused match.",
        ),
      );
    }

    if (match.status !== "paused") {
      return err(
        backendError(
          "MATCH_NOT_PAUSED",
          "Only a paused match can be aborted via this endpoint.",
        ),
      );
    }

    const nowDate = this.#now();
    if (input.reason === "disconnect_timeout") {
      const expiresMs = match.pauseExpiresAt
        ? Date.parse(match.pauseExpiresAt)
        : Number.NaN;
      if (!Number.isFinite(expiresMs) || nowDate.getTime() < expiresMs) {
        return err(
          backendError(
            "PAUSE_TIMEOUT_NOT_REACHED",
            "Pause timeout has not expired yet.",
          ),
        );
      }
    }

    const nowIso = nowDate.toISOString();
    const hostIsDisconnected = match.disconnectedUserIds.includes(
      match.hostUserId,
    );

    // Case 1: Host is disconnected -> close table for all seated participants.
    if (hostIsDisconnected) {
      const closedRes = await this.#repository.abortMatchAndCloseTable({
        matchId: match.matchId,
        tableId: match.tableId,
        abortedReason: "host_disconnected",
        nowIso,
      });
      if (!closedRes.ok) {
        return closedRes;
      }
      if (!closedRes.value) {
        return err(
          backendError("MATCH_NOT_PAUSED", "Match is no longer paused."),
        );
      }

      await this.#broadcaster.publishBatch([
        {
          topic: `table:${match.tableId}`,
          event: "table_closed",
          payload: {
            table_id: match.tableId,
            reason: "host_disconnected",
          },
        },
      ]);

      return ok({ outcome: "table_closed" });
    }

    // Case 2: Only guest(s) disconnected -> remove disconnected guests and return to lobby.
    const abortedReason: MatchAbortReason =
      input.reason === "disconnect_timeout"
        ? "disconnect_timeout"
        : "guest_disconnected";
    const removedUserIds = [...match.disconnectedUserIds];

    const lobbyRes = await this.#repository.abortMatchToLobby({
      matchId: match.matchId,
      tableId: match.tableId,
      abortedReason,
      removedUserIds,
      nowIso,
    });
    if (!lobbyRes.ok) {
      return lobbyRes;
    }
    const lobby = lobbyRes.value;
    if (!lobby) {
      return err(
        backendError("MATCH_NOT_PAUSED", "Match is no longer paused."),
      );
    }

    const serializedLobby = serializeTableLobby(lobby);
    await this.#broadcaster.publishBatch([
      {
        topic: `table:${match.tableId}`,
        event: "match_aborted",
        payload: {
          match_id: match.matchId,
          table_id: match.tableId,
          reason: abortedReason,
          removed_user_ids: removedUserIds,
          lobby: serializedLobby,
        },
      },
      {
        topic: `table:${match.tableId}`,
        event: "table_updated",
        payload: {
          lobby: serializedLobby,
        },
      },
    ]);

    return ok({ outcome: "aborted_to_lobby", lobby });
  }
}
