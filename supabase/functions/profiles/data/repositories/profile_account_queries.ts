import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type {
  GuestMergeOutcome,
  GuestMergeStatus,
} from "../../domain/entities/profile.ts";
import type {
  InsertRegisteredProfileInput,
  RegisteredProfileWriteOutcome,
} from "../../domain/repositories/profile_repository.ts";
import {
  mapProfileRowToEntity,
  PROFILE_ENTITY_COLUMNS,
} from "../dtos/profile_dto.ts";

const POSTGRES_UNIQUE_VIOLATION = "23505";

// Unique index / constraint names from the profiles migrations; Postgres
// reports the violated one in the error message.
const DISPLAY_NAME_UNIQUE_INDEX = "profiles_display_name_lower_key";
const GUEST_CODE_UNIQUE_CONSTRAINT = "profiles_guest_code_key";

const MERGE_STATUSES: ReadonlySet<GuestMergeStatus> = new Set([
  "merged",
  "already_merged",
  "nothing_to_merge",
  "account_not_registered",
  "guest_not_guest",
  "merged_elsewhere",
]);

interface PostgrestLikeError {
  readonly code?: string;
  readonly message?: string;
}

function dbError(message: string, error: PostgrestLikeError): BackendError {
  return backendError("INTERNAL_ERROR", message, {
    details: { dbCode: error.code ?? "unknown" },
  });
}

/** Classifies a `23505` on `profiles`; `null` when it is not a unique violation. */
function classifyUniqueViolation(
  error: PostgrestLikeError,
): RegisteredProfileWriteOutcome | null {
  if (error.code !== POSTGRES_UNIQUE_VIOLATION) {
    return null;
  }
  const message = error.message ?? "";
  if (message.includes(DISPLAY_NAME_UNIQUE_INDEX)) {
    return { kind: "nickname_taken" };
  }
  if (message.includes(GUEST_CODE_UNIQUE_CONSTRAINT)) {
    return { kind: "duplicate_code" };
  }
  // Primary key: a concurrent request created the caller's row first.
  return { kind: "conflict" };
}

/** Inserts a registered profile, classifying unique violations by constraint name. */
export async function insertRegisteredProfile(
  client: SupabaseAdminClient,
  input: InsertRegisteredProfileInput,
): Promise<Result<RegisteredProfileWriteOutcome, BackendError>> {
  const { data, error } = await client
    .from("profiles")
    .insert({
      user_id: input.userId,
      guest_code: input.guestCode,
      display_name: input.displayName,
      account_type: "registered",
    })
    .select(PROFILE_ENTITY_COLUMNS)
    .single();

  if (error) {
    const unique = classifyUniqueViolation(error);
    return unique !== null
      ? ok(unique)
      : err(dbError("Failed to create registered profile.", error));
  }
  return ok({ kind: "written", profile: mapProfileRowToEntity(data) });
}

/** Promotes an unmerged guest row in place; zero matched rows → `conflict`. */
export async function promoteGuestToRegistered(
  client: SupabaseAdminClient,
  userId: string,
  displayName: string,
): Promise<Result<RegisteredProfileWriteOutcome, BackendError>> {
  const { data, error } = await client
    .from("profiles")
    .update({ account_type: "registered", display_name: displayName })
    .eq("user_id", userId)
    .eq("account_type", "guest")
    .is("merged_into_user_id", null)
    .select(PROFILE_ENTITY_COLUMNS)
    .maybeSingle();

  if (error) {
    const unique = classifyUniqueViolation(error);
    return unique !== null
      ? ok(unique)
      : err(dbError("Failed to register guest profile.", error));
  }
  return ok(
    data
      ? { kind: "written", profile: mapProfileRowToEntity(data) }
      : { kind: "conflict" },
  );
}

/** Escapes `ILIKE` wildcards so `_` in a nickname matches literally. */
function escapeLikePattern(value: string): string {
  return value.replace(/[\\%_]/g, (char) => `\\${char}`);
}

/** Case-insensitive exact nickname lookup excluding `exceptUserId`. */
export async function isDisplayNameTaken(
  client: SupabaseAdminClient,
  displayName: string,
  exceptUserId: string,
): Promise<Result<boolean, BackendError>> {
  const { data, error } = await client
    .from("profiles")
    .select("user_id")
    .ilike("display_name", escapeLikePattern(displayName))
    .neq("user_id", exceptUserId)
    .limit(1);

  if (error) {
    return err(dbError("Failed to check nickname availability.", error));
  }
  return ok((data ?? []).length > 0);
}

/** Exact participant count via the `participant_user_ids` GIN index. */
export async function countMatchHistory(
  client: SupabaseAdminClient,
  callerUserId: string,
): Promise<Result<number, BackendError>> {
  const { count, error } = await client
    .from("match_history")
    .select("id", { count: "exact", head: true })
    .contains("participant_user_ids", [callerUserId]);

  if (error) {
    return err(dbError("Failed to count match history.", error));
  }
  return ok(count ?? 0);
}

/** Calls the row-locked `merge_guest_into_account` RPC and validates its jsonb reply. */
export async function mergeGuestIntoAccount(
  client: SupabaseAdminClient,
  guestUserId: string,
  accountUserId: string,
): Promise<Result<GuestMergeOutcome, BackendError>> {
  const { data, error } = await client.rpc("merge_guest_into_account", {
    p_guest_user_id: guestUserId,
    p_account_user_id: accountUserId,
  });

  if (error) {
    return err(dbError("Failed to import guest history.", error));
  }

  const reply = data as { status?: unknown; moved_matches?: unknown } | null;
  const status = reply?.status;
  const moved = reply?.moved_matches;
  if (
    typeof status !== "string" ||
    !MERGE_STATUSES.has(status as GuestMergeStatus) ||
    typeof moved !== "number"
  ) {
    return err(
      backendError("INTERNAL_ERROR", "Unexpected guest import reply."),
    );
  }
  return ok({ status: status as GuestMergeStatus, movedMatches: moved });
}
