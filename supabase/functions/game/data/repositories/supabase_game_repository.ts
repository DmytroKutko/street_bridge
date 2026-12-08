import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  type MultiplayerMatchStatus,
  serializeMatchHistorySummary,
  type TableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type { Json } from "../../../_shared/supabase/database.types.ts";
import type {
  MatchAggregate,
  MatchRecord,
  RecordedMove,
} from "../../domain/entities/match.ts";
import type {
  AbortMatchAndCloseTableInput,
  AbortMatchToLobbyInput,
  CommitMoveInput,
  CommitMoveOutcome,
  GameRepository,
  UpdateMatchPauseInput,
} from "../../domain/repositories/game_repository.ts";
import {
  mapActiveSeatedPlayers,
  mapMatchRowToRecord,
  mapRecordedMoveRow,
  parsePersistedPrivateState,
} from "../dtos/match_dto.ts";
import {
  dbError,
  executeAbortAndCloseTable,
  executeAbortToLobby,
  loadDisplayNames,
} from "./game_query_helpers.ts";

/** Concrete Supabase Postgres implementation of `GameRepository` using admin client. */
export class SupabaseGameRepository implements GameRepository {
  readonly #client: SupabaseAdminClient;

  constructor(client: SupabaseAdminClient) {
    this.#client = client;
  }

  async loadMatchContext(
    matchId: string,
  ): Promise<Result<MatchAggregate | null, BackendError>> {
    const matchRes = await this.#client
      .from("matches")
      .select("*")
      .eq("id", matchId)
      .maybeSingle();
    if (matchRes.error) {
      return dbError("Failed to load match.", matchRes.error.message);
    }
    if (!matchRes.data) {
      return ok(null);
    }

    const matchRow = matchRes.data;
    const [privateRes, tableRes, playersRes] = await Promise.all([
      this.#client
        .from("match_private_states")
        .select("*")
        .eq("match_id", matchId)
        .maybeSingle(),
      this.#client
        .from("tables")
        .select("*")
        .eq("id", matchRow.table_id)
        .maybeSingle(),
      this.#client
        .from("table_players")
        .select("*")
        .eq("table_id", matchRow.table_id)
        .is("left_at", null)
        .order("seat_index", { ascending: true }),
    ]);

    if (privateRes.error) {
      return dbError(
        "Failed to load match private state.",
        privateRes.error.message,
      );
    }
    if (tableRes.error) {
      return dbError("Failed to load match table.", tableRes.error.message);
    }
    if (playersRes.error) {
      return dbError(
        "Failed to load seated players.",
        playersRes.error.message,
      );
    }
    if (!privateRes.data || !tableRes.data) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Match is missing associated private state or table record.",
        ),
      );
    }

    const parsedPrivate = parsePersistedPrivateState(
      privateRes.data.private_state,
    );
    if (!parsedPrivate.ok) return parsedPrivate;

    const playerRows = playersRes.data ?? [];
    const nameMapRes = await loadDisplayNames(
      this.#client,
      playerRows.map((row) => row.user_id),
    );
    if (!nameMapRes.ok) return nameMapRes;

    const hostUserId = tableRes.data.host_user_id;
    return ok({
      match: mapMatchRowToRecord(matchRow, hostUserId),
      privateState: parsedPrivate.value,
      seatedPlayers: mapActiveSeatedPlayers(
        playerRows,
        nameMapRes.value,
        hostUserId,
      ),
    });
  }

  async findMoveById(
    matchId: string,
    moveId: string,
  ): Promise<Result<RecordedMove | null, BackendError>> {
    const res = await this.#client
      .from("match_moves")
      .select("*")
      .eq("id", moveId)
      .eq("match_id", matchId)
      .maybeSingle();
    if (res.error) {
      return dbError("Failed to query match move ledger.", res.error.message);
    }
    return ok(res.data ? mapRecordedMoveRow(res.data) : null);
  }

  async commitMove(
    input: CommitMoveInput,
  ): Promise<Result<CommitMoveOutcome, BackendError>> {
    const rpcRes = await this.#client.rpc("commit_match_move", {
      p_match_id: input.matchId,
      p_table_id: input.tableId,
      p_expected_version: input.expectedVersion,
      p_move_id: input.moveId,
      p_actor_user_id: input.actorUserId,
      p_actor_seat_index: input.actorSeatIndex,
      p_command_type: input.commandType,
      p_command_payload: input.commandPayload as unknown as Json,
      p_result_events: input.resultEvents as unknown as Json,
      p_next_public_state: input.nextPublicState as unknown as Json,
      p_next_private_state: input.nextPrivateState as unknown as Json,
      p_next_match_status: input.nextMatchStatus,
      ...(input.winnerSeatIndex !== undefined && input.winnerSeatIndex !== null
        ? { p_winner_seat_index: input.winnerSeatIndex }
        : {}),
      ...(input.updatedTableLosses !== undefined
        ? {
          p_updated_table_losses: input.updatedTableLosses as unknown as Json,
        }
        : {}),
      ...(input.historyParticipantIds !== undefined
        ? { p_history_participant_ids: [...input.historyParticipantIds] }
        : {}),
      ...(input.historySummary !== undefined
        ? {
          p_history_summary: serializeMatchHistorySummary(
            input.historySummary,
          ) as unknown as Json,
        }
        : {}),
    });

    if (rpcRes.error) {
      // Concurrent duplicate `move_id` PK race resolves cleanly to idempotent replay.
      if (rpcRes.error.code === "23505") {
        return ok({ kind: "duplicate_move" });
      }
      return dbError("Failed to commit match move.", rpcRes.error.message);
    }

    const row = Array.isArray(rpcRes.data) ? rpcRes.data[0] : null;
    if (!row) {
      return err(
        backendError("INTERNAL_ERROR", "commit_match_move returned no result."),
      );
    }
    if (row.committed) {
      return ok({ kind: "committed", stateVersion: row.current_version });
    }
    return ok({
      kind: "conflict",
      currentVersion: row.current_version ?? null,
      currentStatus: (row.current_status as MultiplayerMatchStatus | null) ??
        null,
    });
  }

  async updateMatchPauseState(
    input: UpdateMatchPauseInput,
  ): Promise<Result<MatchRecord | null, BackendError>> {
    const updateRes = await this.#client
      .from("matches")
      .update({
        status: input.status,
        disconnected_user_ids: [...input.disconnectedUserIds],
        paused_at: input.pausedAt,
        pause_expires_at: input.pauseExpiresAt,
      })
      .eq("id", input.matchId)
      .in("status", ["in_progress", "paused"])
      .select("*")
      .maybeSingle();

    if (updateRes.error) {
      return dbError(
        "Failed to update match pause state.",
        updateRes.error.message,
      );
    }
    if (!updateRes.data) {
      return ok(null);
    }

    const tableRes = await this.#client
      .from("tables")
      .select("host_user_id")
      .eq("id", updateRes.data.table_id)
      .single();
    if (tableRes.error) {
      return dbError("Failed to resolve table host.", tableRes.error.message);
    }

    return ok(mapMatchRowToRecord(updateRes.data, tableRes.data.host_user_id));
  }

  abortMatchAndCloseTable(
    input: AbortMatchAndCloseTableInput,
  ): Promise<Result<boolean, BackendError>> {
    return executeAbortAndCloseTable(this.#client, input);
  }

  abortMatchToLobby(
    input: AbortMatchToLobbyInput,
  ): Promise<Result<TableLobby | null, BackendError>> {
    return executeAbortToLobby(this.#client, input);
  }
}
