import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type {
  GuestProfile,
  MatchHistoryEntry,
  PlayerSearchItem,
} from "../../domain/entities/profile.ts";
import type {
  InsertGuestProfileInput,
  InsertGuestProfileOutcome,
  ProfileRepository,
} from "../../domain/repositories/profile_repository.ts";
import {
  mapMatchHistoryRowToEntity,
  mapProfileRowToEntity,
  mapProfileSearchRowToEntity,
} from "../dtos/profile_dto.ts";

const POSTGRES_UNIQUE_VIOLATION = "23505";

/** Postgres-backed `ProfileRepository` using the server-only Supabase admin client. */
export class SupabaseProfileRepository implements ProfileRepository {
  constructor(private readonly client: SupabaseAdminClient) {}

  async findByUserId(
    userId: string,
  ): Promise<Result<GuestProfile | null, BackendError>> {
    const { data, error } = await this.client
      .from("profiles")
      .select("user_id, guest_code, display_name, created_at, updated_at")
      .eq("user_id", userId)
      .maybeSingle();

    if (error) {
      return err(
        backendError("INTERNAL_ERROR", "Failed to load guest profile.", {
          details: { dbCode: error.code ?? "unknown" },
        }),
      );
    }

    return ok(data ? mapProfileRowToEntity(data) : null);
  }

  async insertGuestProfile(
    input: InsertGuestProfileInput,
  ): Promise<Result<InsertGuestProfileOutcome, BackendError>> {
    const { data, error } = await this.client
      .from("profiles")
      .insert({
        user_id: input.userId,
        guest_code: input.guestCode,
        display_name: input.displayName,
      })
      .select("user_id, guest_code, display_name, created_at, updated_at")
      .single();

    if (error) {
      if (error.code === POSTGRES_UNIQUE_VIOLATION) {
        // Distinguish concurrent duplicate `user_id` inserts from a `guest_code` collision.
        const existingResult = await this.findByUserId(input.userId);
        if (existingResult.ok && existingResult.value !== null) {
          return ok({
            duplicateCode: false,
            alreadyExisted: true,
            profile: existingResult.value,
          });
        }
        return ok({ duplicateCode: true });
      }

      return err(
        backendError("INTERNAL_ERROR", "Failed to create guest profile.", {
          details: { dbCode: error.code ?? "unknown" },
        }),
      );
    }

    return ok({
      duplicateCode: false,
      profile: mapProfileRowToEntity(data),
    });
  }

  async searchByDigits(
    callerUserId: string,
    digits: string,
    limit: number,
  ): Promise<Result<readonly PlayerSearchItem[], BackendError>> {
    let query = this.client
      .from("profiles")
      .select("user_id, guest_code, display_name")
      .neq("user_id", callerUserId);

    if (digits.length > 0) {
      query = query.ilike("guest_code", `%${digits}%`);
    }

    const { data: profileRows, error: profilesError } = await query
      .order("updated_at", { ascending: false })
      .limit(limit);

    if (profilesError) {
      return err(
        backendError("INTERNAL_ERROR", "Failed to search player profiles.", {
          details: { dbCode: profilesError.code ?? "unknown" },
        }),
      );
    }

    if (!profileRows || profileRows.length === 0) {
      return ok([]);
    }

    const matchedIds = profileRows.map((row) => row.user_id);
    const { data: activeSeatRows, error: seatsError } = await this.client
      .from("table_players")
      .select("user_id")
      .is("left_at", null)
      .in("user_id", matchedIds);

    if (seatsError) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Failed to resolve player table availability.",
          { details: { dbCode: seatsError.code ?? "unknown" } },
        ),
      );
    }

    const activeUserIds = new Set(
      (activeSeatRows ?? []).map((seat) => seat.user_id),
    );

    return ok(
      profileRows.map((row) =>
        mapProfileSearchRowToEntity(row, activeUserIds.has(row.user_id))
      ),
    );
  }

  async listMatchHistory(
    callerUserId: string,
    limit: number,
  ): Promise<Result<readonly MatchHistoryEntry[], BackendError>> {
    const { data, error } = await this.client
      .from("match_history")
      .select("id, table_id, match_id, summary, finished_at")
      .contains("participant_user_ids", [callerUserId])
      .order("finished_at", { ascending: false })
      .limit(limit);

    if (error) {
      return err(
        backendError("INTERNAL_ERROR", "Failed to load match history.", {
          details: { dbCode: error.code ?? "unknown" },
        }),
      );
    }

    const entries: MatchHistoryEntry[] = [];
    for (const row of data ?? []) {
      const mapped = mapMatchHistoryRowToEntity(row);
      if (mapped !== null) {
        entries.push(mapped);
      }
    }
    return ok(entries);
  }
}
