# Street Bridge — MVP Backend, Entities & WebSocket Protocol Specification

This document is the authoritative engineering specification for the **Street Bridge** Supabase backend (Postgres, TypeScript / Deno 2 Edge Functions, and Supabase Realtime WebSockets). It bridges the database schema & rules engine (`supabase/migrations/`, `supabase/functions/_shared/game_rules/`) with the upcoming Edge Functions implementation and the Flutter + Flame client ([`docs/mvp-client-spec.md`](mvp-client-spec.md)).

> **Implementation Rules:** Follow [`skills/project/supabase-backend.md`](../skills/project/supabase-backend.md) and [`skills/project/game-rules-engine.md`](../skills/project/game-rules-engine.md) when implementing every module defined here.

---

## 1. System Overview & Architectural Guarantees

* **Scope (MVP):** Strictly **2 to 4 human players** (minimum 2 seated players to start). Bots, editable nicknames, custom avatars, and public table browsers are post-MVP. Stage 10.0 adds optional registered accounts (email+password, Google, Apple) and a one-time guest history import.
* **Authentication Model:**
  * Each device/browser profile keeps one **persistent Firebase Anonymous** user across launches and Exit (`text`, non-UUID UID). The client calls `signInAnonymously()` only on first launch or when the stored user is permanently invalid; uninstalling, clearing app data, or switching browser/device yields a new UID unless the player signs in to a registered account (Stage 10.0). Registering links the credential to the guest UID (`linkWithCredential`, UID unchanged); signing in to an existing account switches to that account's UID and the guest history can be moved once through `POST /profiles/merge-guest`.
  * `POST /profiles/ensure` is idempotent per UID, so a returning guest always receives the same `Guest_XXXX` profile and keeps its match history.
  * The client calls `POST /functions/v1/profiles/ensure` with `Authorization: Bearer <firebase_id_token>` and `apikey: <supabase_publishable_key>`.
  * Edge Functions validate Firebase RS256 ID tokens cryptographically via `supabase/functions/_shared/auth/firebase_jwt.ts` (compatible with both Firebase Spark free tier and Blaze).
  * Database mutations execute through the server-only Supabase admin client inside Edge Functions; direct client access via PostgREST is strictly `SELECT`-only and gated by RLS using `((select auth.jwt()) ->> 'sub')`.
* **Fat-Function Clean Architecture (`supabase/functions/`):**
  * `health/` — liveness + auth verification probe (implemented).
  * `profiles/` — anonymous `Guest_XXXX` provisioning, registered-account nicknames, guest history merge, and live digit search.
  * `tables/` — private invite-only lobby, invites, server bots (`Bot_XXXX`), host kick / bot removal, start match, play again, leave, and close.
  * `game/` — authoritative gameplay commands, anti-cheat player views, pause/reconnect, and abort.
  * Each domain Fat Function uses **Hono** (`jsr:@hono/hono`), **Zod** (`npm:zod`), and strict `index.ts → domain/ → data/` separation with `Result<T, E>`.
* **Concurrency & Anti-Cheat Invariants:**
  1. **Optimistic Concurrency (`state_version`):** Every gameplay mutation carries `expected_version`. Concurrent/stale requests fail safely with `409 VERSION_CONFLICT` plus the caller's latest `SanitizedPlayerView`.
  2. **Idempotency (`move_id`):** Every mutating gameplay command carries a client-generated UUID (`move_id`). Retries after mobile reconnects return `200 OK` with `idempotentReplay: true` and the already-committed state instead of re-applying the move.
  3. **Zero Card Leaks:** Full deck order, all players' hands, and per-player private hand channel secrets live exclusively in `public.match_private_states` (RLS enabled with **zero** client policies). Public Broadcast events never contain private hands.
  4. **Private Realtime Only:** Every channel is a Supabase Realtime **private** channel authorized by RLS on `realtime.messages` (§6.1). Clients may only publish Presence; every Broadcast event is server-authored, so clients can never spoof gameplay or lobby events.
  5. **Row-Locked Lifecycle Writes:** Moves, disconnect pause/resume bookkeeping, and paused-match aborts each run inside a single `service_role`-only RPC that takes `FOR UPDATE` on the `matches` row, so concurrent requests serialize instead of losing updates or leaving half-closed tables.

---

## 2. Database Schema & Delta Migration Specification

### 2.1 Existing Tables (`20261208182000_initial_street_bridge_schema.sql`)

| Table | Purpose | Key Invariants |
| --- | --- | --- |
| `public.profiles` | Guest and registered profiles | `user_id text PK`, `guest_code text UNIQUE` (`^[0-9]{4}$`, kept for every profile), `account_type text` (`'guest'` \| `'registered'`), `display_name` (`'Guest_' \|\| guest_code` for guests; `^[A-Za-z0-9_]{3,16}$` for registered), unique index on `lower(display_name)`, `merged_into_user_id text` (FK → `profiles`, indexed), `merged_at timestamptz` |
| `public.tables` | Private invite-only tables | `status in ('waiting', 'playing', 'match_finished', 'closed')`, `max_players between 2 and 4` |
| `public.table_players` | Seated players & `table_losses` | Partial unique indexes enforce unique active seat `0..3` per table AND **at most one active table per `user_id`** (`where left_at is null`) |
| `public.table_invites` | Persistent invite records | `status in ('pending', 'accepted', 'declined', 'cancelled', 'expired')`, 5-min expiry, no self-invite |
| `public.matches` | Public match state + version | `state_version integer >= 1`, `public_state jsonb`, `last_move_id uuid` |
| `public.match_private_states` | Hidden deck, hands & secrets | Zero client RLS policies; Edge Functions admin client only |
| `public.match_moves` | Idempotent move ledger | `id uuid PK` (`move_id`), unique `(match_id, state_version)` |
| `public.match_history` | Completed match records | **ONLY completed matches (`±125`)**; `aborted` matches are never inserted |

### 2.2 Required Delta Migration (Before Edge Function Implementation)

Create a new versioned migration (`supabase/migrations/<timestamp>_match_pause_and_abort.sql`) and re-run `supabase gen types typescript --local` + `supabase db advisors`:

```sql
-- Extend match status lifecycle to support disconnect pause and match abort.
alter table public.matches
  drop constraint if exists matches_status_check;

alter table public.matches
  add constraint matches_status_check
    check (status in ('in_progress', 'paused', 'finished', 'aborted'));

alter table public.matches
  add column if not exists disconnected_user_ids text[] not null default '{}',
  add column if not exists paused_at timestamptz,
  add column if not exists pause_expires_at timestamptz,
  add column if not exists aborted_reason text
    check (
      aborted_reason is null
      or aborted_reason in (
        'player_left',
        'host_disconnected',
        'guest_disconnected',
        'disconnect_timeout',
        'host_closed'
      )
    );

create index if not exists matches_paused_expires_idx
  on public.matches (pause_expires_at)
  where (status = 'paused');

alter table public.match_moves
  add column if not exists result_events jsonb not null default '[]'::jsonb;
```

A follow-up migration (`<timestamp>_private_realtime_and_atomic_match_lifecycle.sql`) adds the `realtime.messages` RLS policies (§6.1) and two more `service_role`-only row-locked RPCs: `public.set_match_player_connection(p_match_id, p_user_id, p_connected, p_now, p_pause_timeout_seconds)` (atomic `array_append` / `array_remove` on `disconnected_user_ids` plus `in_progress` ↔ `paused` transitions; returns `previous_status`, `was_disconnected`, `current_status`, or no row once the match is `finished`/`aborted`) and `public.abort_paused_match(p_match_id, p_table_id, p_aborted_reason, p_close_table, p_removed_user_ids, p_now)` (aborts a `paused` match and either closes the table — all seats vacated, pending invites cancelled — or vacates only the removed players and returns the table to `waiting`, in one transaction).

In addition, the migration defines a `service_role`-only transactional RPC (`public.commit_match_move`, `security invoker`, `set search_path = ''`) that atomically acquires `FOR UPDATE` on `matches`, verifies `status = 'in_progress'` and `state_version = expected_version`, updates `matches` and `match_private_states`, inserts `match_moves` (with `result_events`), and—only when the match finishes via `±125`—updates `tables.status`, `table_players.table_losses`, and `match_history`. The same RPC also commits the round-end Continue confirmations (`command_type = 'round_continue'`, §5.3); migration `20261213120000_round_continue_command_type.sql` widens the `match_moves.command_type` check to allow it.

### 2.3 JSONB Payload Contracts (`matches.public_state` & `match_private_states.private_state`)

* **`matches.public_state`** (persisted public projection; safe for seated participants):
  ```ts
  export interface PersistedMatchPublicState {
    readonly tableId: string;
    readonly hostUserId: string;
    readonly matchNumber: number;
    readonly roundNumber: number;
    readonly drawDeckCount: number;
    readonly topDiscardCard: Card | null;
    readonly activeSuit: Suit;
    readonly topRank: Rank;
    readonly consecutiveSameRankCount: number;
    readonly activeSeatIndex: number;
    readonly hasDrawnThisTurn: boolean;
    readonly uncoveredSixPending: boolean;
    readonly matchScores: Readonly<Record<number, number>>;
    readonly tableLosses: Readonly<Record<number, number>>;
    readonly winnerSeatIndex: number | null;
    readonly loserSeatIndices: readonly number[];
    readonly players: readonly SanitizedSeatSummary[];
  }
  ```
* **`match_private_states.private_state`** (server-only authoritative snapshot):
  ```ts
  export interface PersistedMatchPrivateState {
    /** Full immutable TableSessionState consumed directly by `_shared/game_rules/`. */
    readonly session: TableSessionState;
    /** Cryptographically random UUID per seated userId powering `hand:<matchId>:<secret>`. */
    readonly playerChannelSecrets: Readonly<Record<string, string>>;
    /** Seed counter / deterministic PRNG trace metadata for debugging. */
    readonly rngSeed: number;
  }
  ```

### 2.4 Stage 10.0 Migration (`20261213100000_registered_accounts_and_guest_merge.sql`)
* Adds `profiles.account_type` (`guest` default / `registered`), `merged_into_user_id` (FK → `profiles(user_id)`, indexed), `merged_at`; relaxes the `display_name` check per `account_type` (guest rows keep `Guest_<code>`; registered rows match `^[A-Za-z0-9_]{3,16}$` and may not start with `Guest_` / `Bot_`); adds the unique index on `lower(display_name)`.
* Adds service-role-only RPC `public.merge_guest_into_account(guest, account)` (see §5.1 `POST /merge-guest`). It runs in **one transaction** with row locks on both profiles, so concurrent calls serialize and the operation is idempotent.
* Merge semantics: in `match_history`, `participant_user_ids` and `summary.players[].user_id` / `display_name` are rewritten guest → account for rows where **only the guest** played; rows where **both** UIDs played are left untouched; the guest profile is then marked `merged_into_user_id` / `merged_at` and is **excluded from `GET /search`**. `table_losses` and other per-table data are not moved.

---

### 2.5 Stage 10.5 Migration — Server Bots (`20261213150000_server_bots.sql`)

Bots are server-driven seats with **no Firebase profile and no history of their own**.

* **`table_players`:** `user_id` becomes nullable; new `is_bot boolean not null default false` and `bot_code text` (`^[0-9]{4}$`). Check `table_players_bot_identity_check`: a bot row has `user_id is null` and a `bot_code`, a human row has a `user_id` and no `bot_code` (the FK to `profiles` therefore only applies to humans). Partial unique index `table_players_active_bot_code_uidx (table_id, bot_code) where left_at is null and is_bot` keeps `Bot_XXXX` unique per table.
* **Domain identity:** Edge Functions address a bot by the synthetic id **`bot:XXXX`** (never a Firebase UID — those contain no `:`) with display name **`Bot_XXXX`** (`_shared/multiplayer/bots.ts`). Session seats carry `PlayerSeat.isBot`; lobby seats and sanitized seat summaries expose `is_bot`.
* **`match_moves`:** `actor_user_id` becomes nullable and `actor_is_bot boolean` is added (check `actor_is_bot = (actor_user_id is null)`). `commit_match_move` keeps its signature; `p_actor_user_id = null` records a bot move.
* **`match_history`:** `participant_user_ids` lists **humans only** (check widened to `1..4`, so a solo host + bots match has one participant; `GET /profiles/history` and `/history-count` therefore never count bots). Generated column `with_bots boolean` (`summary ->> 'with_bots'`) marks bot matches; the summary also carries `players[].is_bot`.
* **Casual only:** bot matches never affect a future rating; ranked play can reject tables that have an active `is_bot` seat and filter history by `with_bots`.
* **RLS:** unchanged — bot rows are read through the existing participant policies and are only written by the service role.

## 3. Canonical Domain Entities (TypeScript Contracts)

All HTTP JSON responses use **snake_case** on the wire (matching Postgres & Dart `@JsonSerializable(fieldRename: FieldRename.snake)`), while pure TypeScript `domain/entities/` use **camelCase**. Every entity below documents its canonical TypeScript domain model and wire JSON shape.

### 3.1 Profiles & Availability

```ts
export interface GuestProfile {
  readonly userId: string;       // wire: user_id (Firebase UID)
  readonly guestCode: string;    // wire: guest_code ("0000".."9999")
  readonly displayName: string;  // wire: display_name ("Guest_XXXX", or the chosen nickname when registered)
  readonly accountType: "guest" | "registered"; // wire: account_type
  readonly createdAt: string;    // wire: created_at (ISO-8601 UTC)
}

export type PlayerAvailability = "online" | "in_table" | "offline";

export interface PlayerSearchItem {
  readonly userId: string;       // wire: user_id
  readonly guestCode: string;    // wire: guest_code
  readonly displayName: string;  // wire: display_name
  /** Authoritative DB flag: true if user currently has an active row in table_players. */
  readonly inTable: boolean;     // wire: in_table
}
```

> **How 🟢 / 🔴 / ⚫ Availability Is Computed:**
> The client combines live `presence:players` (Presence) with `PlayerSearchItem.inTable`:
> * Present in `presence:players` AND `inTable === false` → **`online`** (🟢 `#22C55E`, clickable to invite).
> * `inTable === true` (whether currently connected or temporarily disconnected from a paused table) → **`in_table`** (🔴 `#F43F5E`, disabled).
> * Not present in `presence:players` AND `inTable === false` → **`offline`** (⚫ `#64748B`, disabled).

### 3.2 Tables, Seats & Invites

```ts
export type TableStatus = "waiting" | "playing" | "match_finished" | "closed";

export type TableInviteStatus =
  | "pending"
  | "accepted"
  | "declined"
  | "cancelled"
  | "expired";

export interface SeatedPlayer {
  readonly seatIndex: number;    // wire: seat_index (0..3; host is always 0)
  readonly userId: string;       // wire: user_id
  readonly displayName: string;  // wire: display_name
  readonly isHost: boolean;      // wire: is_host
  readonly tableLosses: number;  // wire: table_losses
  readonly isConnected: boolean; // wire: is_connected (derived from disconnected_user_ids; always true for bots)
  readonly joinedAt: string;     // wire: joined_at
  readonly isBot: boolean;       // wire: is_bot (bot seats: user_id "bot:XXXX", display_name "Bot_XXXX")
}

export interface TableInvite {
  readonly inviteId: string;           // wire: invite_id
  readonly tableId: string;            // wire: table_id
  readonly inviterUserId: string;      // wire: inviter_user_id
  readonly inviterDisplayName: string; // wire: inviter_display_name
  readonly inviteeUserId: string;      // wire: invitee_user_id
  readonly inviteeDisplayName: string; // wire: invitee_display_name
  readonly status: TableInviteStatus;  // wire: status
  readonly createdAt: string;          // wire: created_at
  readonly expiresAt: string;          // wire: expires_at
}

export interface TableLobby {
  readonly tableId: string;                      // wire: table_id
  readonly hostUserId: string;                   // wire: host_user_id
  readonly status: TableStatus;                  // wire: status
  readonly maxPlayers: number;                   // wire: max_players (4 in MVP)
  readonly players: readonly SeatedPlayer[];     // wire: players (ordered by seat_index)
  readonly pendingInvites: readonly TableInvite[]; // wire: pending_invites (visible to host)
  readonly activeMatchId: string | null;         // wire: active_match_id
  readonly updatedAt: string;                    // wire: updated_at
}

export interface CurrentSessionContext {
  readonly profile: GuestProfile;
  /** Non-null if caller is currently seated at an unclosed table (drives Main Menu Reconnect). */
  readonly activeTable: TableLobby | null;
  /** Non-null if caller's active table has an in_progress or paused match. */
  readonly activeMatch: ActiveMatchSummary | null;
  /** Pending invites addressed to the caller (if not currently seated at a table). */
  readonly pendingInvites: readonly TableInvite[];
}

export interface ActiveMatchSummary {
  readonly matchId: string;               // wire: match_id
  readonly tableId: string;               // wire: table_id
  readonly matchNumber: number;           // wire: match_number
  readonly status: MultiplayerMatchStatus;// wire: status
  readonly stateVersion: number;          // wire: state_version
  readonly pauseState: MatchPauseState | null; // wire: pause_state
  readonly canReconnect: boolean;         // wire: can_reconnect
}
```

### 3.3 Multiplayer Match State, Pause, Moves & History

```ts
export type MultiplayerMatchStatus =
  | "in_progress"
  | "paused"
  | "finished"
  | "aborted";

export type MatchAbortReason =
  | "player_left"
  | "host_disconnected"
  | "guest_disconnected"
  | "disconnect_timeout"
  | "host_closed";

export interface MatchPauseState {
  readonly disconnectedUserIds: readonly string[];      // wire: disconnected_user_ids
  readonly disconnectedDisplayNames: readonly string[]; // wire: disconnected_display_names
  readonly pausedAt: string;                            // wire: paused_at (ISO-8601 UTC)
  readonly pauseExpiresAt: string;                      // wire: pause_expires_at (pausedAt + 120s)
  readonly graceWindowSeconds: number;                  // wire: grace_window_seconds (15)
  readonly timeoutSeconds: number;                      // wire: timeout_seconds (120)
}

/**
 * Multiplayer extension of `_shared/game_rules/types.ts` SanitizedPlayerView.
 * Always scoped to a single authenticated viewer; opponents' cards are never included.
 */
export interface MultiplayerPlayerView {
  readonly matchId: string;                 // wire: match_id
  readonly tableId: string;                 // wire: table_id
  readonly stateVersion: number;            // wire: state_version
  readonly matchStatus: MultiplayerMatchStatus; // wire: match_status
  readonly pauseState: MatchPauseState | null;  // wire: pause_state
  /** Unguessable private Broadcast topic for this viewer's hand updates. */
  readonly handChannelTopic: string;        // wire: hand_channel_topic (`hand:<matchId>:<secret>`)
  /** Core rules view produced by `sanitizeViewForPlayer()`. */
  readonly view: SanitizedPlayerView;       // wire: view
}

export interface MoveReceipt {
  readonly matchId: string;                 // wire: match_id
  readonly moveId: string;                  // wire: move_id
  readonly idempotentReplay: boolean;       // wire: idempotent_replay
  readonly stateVersion: number;            // wire: state_version
  readonly events: readonly TurnEvent[];    // wire: events
  readonly playerView: MultiplayerPlayerView; // wire: player_view
}

/**
 * Round-end additions (wire, snake_case). `round_ended` events and the sanitized `view` carry:
 *   round_ended.final_hands          { [seat]: Card[] }  cards left in every hand (penalty basis)
 *   round_ended.finisher_last_move   Card[] | null       play order; ONLY when reason == 'empty_hand'
 *   view.round_end                   same shape as round_ended without `type`; exposed only while the
 *                                    gate is open or after the match finished (null otherwise)
 *   view.round_continue              { next_round_lead_seat, confirmed_seat_indices, deadline_at } | null
 * While `round_continue` is non-null, `view.active_seat_index` is null.
 */
export interface RoundContinueReceipt {
  readonly matchId: string;                 // wire: match_id
  readonly stateVersion: number;            // wire: state_version
  readonly events: readonly TurnEvent[];    // wire: events (empty when nothing changed)
  readonly playerView: MultiplayerPlayerView; // wire: player_view
}

export interface MatchHistoryPlayerSummary {
  readonly seatIndex: number;
  readonly userId: string;
  readonly displayName: string;
  readonly finalMatchScore: number;
  readonly tableLossesAfter: number;
  readonly isWinner: boolean;
  readonly isLoser: boolean;
  readonly isBot: boolean;        // wire: is_bot
}

/** Recorded ONLY when a match finishes via ±125 rules (never on abort). */
export interface MatchHistoryRecord {
  readonly id: string;
  readonly tableId: string;
  readonly matchId: string;
  readonly matchNumber: number;
  readonly endReason: "score_over_limit" | "instant_negative_win";
  readonly withBots: boolean;     // wire: summary.with_bots (also the generated `with_bots` column)
  readonly players: readonly MatchHistoryPlayerSummary[];
  readonly finishedAt: string;
}
```

Sanitized seat summaries in `player_view.view.players[]` also carry `is_bot`.

### 3.4 Standard API Response & Error Envelopes

Every Edge Function returns consistent JSON envelopes:

```ts
// Success (200 OK / 201 Created)
export interface ApiSuccessEnvelope<T> {
  readonly ok: true;
  readonly data: T;
  readonly server_time: string; // ISO-8601 UTC (used by clients to sync pause countdowns)
}

// Error (4xx / 5xx)
export interface ApiErrorEnvelope {
  readonly ok: false;
  readonly error: {
    readonly code: BackendErrorCode;
    readonly message: string;
    readonly details?: Readonly<Record<string, unknown>>;
  };
  /** Included on 409 VERSION_CONFLICT / MATCH_PAUSED so client can resync immediately. */
  readonly current_player_view?: MultiplayerPlayerView;
  readonly server_time: string;
}
```

---

## 4. Canonical Error Code Registry (`_shared/errors/result.ts`)

| Error Code | HTTP Status | Meaning / Trigger | Client Action |
| --- | --- | --- | --- |
| `VALIDATION_ERROR` | `400` | Zod schema validation failed | Log & surface developer/form error |
| `UNAUTHORIZED` | `401` | Missing, expired, or invalid Firebase JWT | Refresh Firebase ID token or re-authenticate |
| `FORBIDDEN` | `403` | Non-host calling host-only action, or non-participant accessing table/match | Show toast; resync current session |
| `NOT_FOUND` | `404` | Profile, table, invite, or match not found | Navigate back to Main Menu |
| `PROFILE_CODE_EXHAUSTED` | `503` | All retry attempts failed to allocate unique `Guest_XXXX` | Show retry prompt |
| `REGISTRATION_REQUIRED` | `409` | Non-anonymous caller has no profile (`/ensure`) or the account is not registered (`/merge-guest`) | Open `/account/nickname` |
| `ANONYMOUS_ACCOUNT` | `403` | `/register` called by an anonymous (guest) token | Treat as a client bug; keep guest |
| `NICKNAME_INVALID` | `400` | Not `^[A-Za-z0-9_]{3,16}$` or reserved `Guest_` / `Bot_` prefix | Inline field error |
| `NICKNAME_TAKEN` | `409` | Case-insensitive nickname already used | Inline field error |
| `ALREADY_REGISTERED` | `409` | Registered account tries to register a different nickname (editing is out of scope) | Keep current nickname |
| `GUEST_TOKEN_INVALID` | `403` | `guest_id_token` failed Firebase verification | Drop the pending import |
| `GUEST_NOT_ANONYMOUS` | `409` | `guest_id_token` belongs to a non-anonymous user | Drop the pending import |
| `GUEST_ALREADY_MERGED` | `409` | Guest profile was already merged into another account (also `/register` on a merged guest row) | Drop the pending import |
| `ALREADY_IN_TABLE` | `409` | Caller or invitee already has an active `table_players` row | Disable invite / offer Reconnect |
| `TABLE_FULL` | `409` | Table already has 4 seated players (or pending invites fill remaining slots) | Refresh Lobby |
| `TABLE_NOT_WAITING` | `409` | Action requires `tables.status == 'waiting'` (e.g., invite/start) | Sync table state |
| `TABLE_NOT_FINISHED` | `409` | `play-again` called when `tables.status != 'match_finished'` | Sync table state |
| `NOT_ENOUGH_PLAYERS` | `409` | Host attempted to start/play-again with `< 2` seated players | Keep `Start Game` disabled |
| `INVITE_ALREADY_PENDING` | `409` | Active pending invite already exists for `(table_id, invitee_user_id)` | Show pending badge |
| `INVITE_NOT_PENDING` | `409` | Invite was already accepted, declined, cancelled, or expired | Dismiss invite modal |
| `INVITE_EXPIRED` | `410` | Invite passed `expires_at` (5 minutes) | Dismiss invite modal with info toast |
| `CANNOT_KICK_HOST` | `400` | Host attempted to kick themselves | Ignore / use Close Table |
| `VERSION_CONFLICT` | `409` | `expected_version !== matches.state_version` | Replace local state with `current_player_view` |
| `MATCH_PAUSED` | `409` | Gameplay move attempted while `matches.status == 'paused'` | Display Paused Match modal from `current_player_view` |
| `MATCH_NOT_PAUSED` | `409` | `abort` or `resume` called when match is not paused | Sync current match state |
| `PAUSE_TIMEOUT_NOT_REACHED` | `409` | `abort` with `reason: 'disconnect_timeout'` called before `pause_expires_at` | Keep waiting or use `user_decision` |
| `RULE_*` (`RuleErrorCode`) | `422` | Rules engine rejected move (`NOT_ACTIVE_PLAYER`, `ILLEGAL_SEQUENCE`, `UNCOVERED_SIX`, `DECLARED_SUIT_REQUIRED`, `ALREADY_DRAWN`, `MUST_DRAW_BEFORE_PASS`, etc.) | Clear invalid draft & show rule hint |
| `RULE_ROUND_AWAITING_CONTINUE` | `422` | A gameplay action (`play-turn`, `draw-card`, `pass-turn`) was sent while the round-end Continue gate is open | Show the round results modal; send Continue |
| `RULE_ROUND_NOT_AWAITING_CONTINUE` | `422` | Rules-level only: `confirmRoundContinue` called with no open gate (the `round/continue` route replays the current snapshot instead of failing) | Resync from `player_view` |
| `INTERNAL_ERROR` | `500` | Unexpected database/runtime error | Log to Talker/Crashlytics, show retry toast |

---

## 5. HTTP Edge Function API Contract

All endpoints below require headers:
* `Authorization: Bearer <firebase_id_token>`
* `apikey: <supabase_publishable_key>`
* `Content-Type: application/json` (for `POST`/`DELETE` with body)

> All `supabase/config.jsonc` entries for `profiles`, `tables`, and `game` set `"verify_jwt": false` at the gateway and enforce strict cryptographic RS256 Firebase JWT verification via `_shared/auth/guard.ts` inside Hono middleware (allowing CORS `OPTIONS` preflight and Spark-tier Firebase tokens cleanly).

### 5.1 `profiles` Fat Function (`/functions/v1/profiles`)

| Method & Path | Request Payload / Query | Response `data` | Side Effects & Business Rules |
| --- | --- | --- | --- |
| `POST /ensure` | `{}` (empty body) | `GuestProfile` (`200` if exists, `201` if created) | Checks `public.profiles` by verified `user_id`. **Anonymous caller:** if absent, generates random 4-digit code (`0000`–`9999`), inserts `display_name = 'Guest_' + code`, retrying up to 15 times on Postgres `23505` unique violation. **Non-anonymous caller:** existing profile → `200` (a just-linked guest UID keeps `account_type: 'guest'` until `/register`); no profile → `409 REGISTRATION_REQUIRED` (never auto-creates a guest row). |
| `GET /nickname-available` | `?display_name=<string>` | `{ display_name, available: boolean, reason: null \| "invalid" \| "taken" }` (`200`) | Any authenticated caller. Applies the nickname rules (`^[A-Za-z0-9_]{3,16}$`, `Guest_` / `Bot_` prefixes reserved, case-insensitive uniqueness). |
| `POST /register` | `{ display_name }` | `GuestProfile` with `account_type: 'registered'` (`200` upgraded / idempotent, `201` created) | **Non-anonymous only** (`403 ANONYMOUS_ACCOUNT`). Validates the nickname (`400 NICKNAME_INVALID`, `409 NICKNAME_TAKEN`). A linked guest row is **upgraded in place** (same `guest_code`, history intact, `200`); no row → new registered profile with a fresh `guest_code` (`201`); same name again → `200` (idempotent); a different name when already registered → `409 ALREADY_REGISTERED`; merged guest row → `409 GUEST_ALREADY_MERGED`. |
| `GET /history-count` | none | `{ count: number }` | Number of `match_history` rows with the caller in `participant_user_ids`; used for the guest-import prompt. |
| `POST /merge-guest` | `{ guest_id_token: string }` | `{ merged, already_merged, moved_matches }` (`200`) | Caller must be a **registered, non-anonymous** account (`409 REGISTRATION_REQUIRED` otherwise). Verifies the guest's Firebase ID token (`403 GUEST_TOKEN_INVALID`; not anonymous → `409 GUEST_NOT_ANONYMOUS`), then calls RPC `merge_guest_into_account` (§2.4) in one transaction. **Idempotent:** a repeat returns `200` with `already_merged: true`. Guest merged into a different account → `409 GUEST_ALREADY_MERGED`; guest never had a profile → `200 { merged: false, moved_matches: 0 }`. **One-time import:** the client offers it once and discards the guest token afterwards; rows where both UIDs played are not touched. |
| `GET /search` | `?digits=<0..4 digits>&limit=20` | `{ items: PlayerSearchItem[] }` | Validates `digits` matches `/^[0-9]{0,4}$/` and `limit` in `1..50`. Queries `public.profiles` where `user_id <> caller`, `merged_into_user_id is null` (merged guests are excluded) and (if `digits` non-empty) `guest_code ILIKE '%<digits>%'`, left-joined against active `public.table_players` (`left_at is null`) to compute `in_table`. Ordered by `updated_at desc`. |
| `GET /history` | `?limit=50` | `{ items: MatchHistoryRow[] }` | Validates `limit` in `1..100`. Queries `public.match_history` filtered strictly by `participant_user_ids @> ARRAY[caller]` (GIN index), ordered by `finished_at desc`. Returns `[]` when the player has no completed (`±125`) matches yet. |
| `POST /realtime-token` | `{}` (empty body) | `{ token: string, expires_at: string }` (`200`) | Exchanges the verified Firebase identity for a 1-hour HS256 JWT signed with the project JWT secret (`REALTIME_JWT_SECRET`): `sub` = Firebase UID, `role = 'authenticated'`, `aud = 'authenticated'`. Used only as the Realtime socket token, because Firebase ID tokens carry no `role` claim (Supabase maps them to `anon`) and a local Realtime container cannot verify them. Fails closed with `500 INTERNAL_ERROR` when the secret is not configured. |

### 5.2 `tables` Fat Function (`/functions/v1/tables`)

| Method & Path | Request Payload (Zod) | Response `data` | Side Effects, Invariants & Realtime Broadcasts |
| --- | --- | --- | --- |
| `POST /` | `{}` | `{ lobby: TableLobby }` (`201`) | Fails `409 ALREADY_IN_TABLE` if caller has an active `table_players` row. Creates `tables` (`status='waiting'`, `max_players=4`) and inserts host in `table_players` at `seat_index = 0`. |
| `GET /current` | — | `CurrentSessionContext` (`200`) | Returns caller's `profile`, active `table` (if seated with `left_at is null`), `activeMatch` summary (if `in_progress` or `paused`, including `pauseState` and `canReconnect: true`), and caller's unexpired `pending` invites. |
| `POST /:tableId/invites` | `{ invitee_user_id: string }` | `{ invite: TableInvite, lobby: TableLobby }` (`201`) | **Host only.** Requires `tables.status == 'waiting'`. Rejects self-invite (`400`), invitee `inTable` (`409 ALREADY_IN_TABLE`), seated count `>= 4` (`409 TABLE_FULL`), or duplicate pending invite (`409 INVITE_ALREADY_PENDING`). Marks expired invites first. Inserts `table_invites` (`expires_at = now() + 5m`). Broadcasts `invite_received` to `user:<inviteeUid>` and `table_updated` to `table:<tableId>`. |
| `DELETE /:tableId/invites/:inviteId` | — | `{ lobby: TableLobby }` (`200`) | **Host only.** Sets pending invite `status = 'cancelled'`, `responded_at = now()`. Broadcasts `invite_cancelled` to `user:<inviteeUid>` and `table_updated` to `table:<tableId>`. |
| `POST /invites/:inviteId/respond` | `{ action: "accept" \| "decline" }` | `{ status: "accepted" \| "declined", lobby?: TableLobby }` (`200`) | **Invitee only.** Checks `status == 'pending'` and `expires_at > now()` (else updates to `'expired'` and returns `410 INVITE_EXPIRED`). On `decline`: updates invite to `'declined'`, broadcasts `invite_declined` + `table_updated` to `table:<tableId>`. On `accept`: verifies `tables.status == 'waiting'`, caller not in another table (`409 ALREADY_IN_TABLE`), and free seat exists in `1..3` (`409 TABLE_FULL`); inserts `table_players` at lowest free `seat_index`, marks invite `'accepted'`, broadcasts `player_joined` + `table_updated` to `table:<tableId>`. |
| `POST /:tableId/bots` | `{}` | `{ lobby: TableLobby }` (`200`) | **Host only** (`403 FORBIDDEN`). Allowed when `tables.status in ('waiting', 'match_finished')` (`409 TABLE_NOT_WAITING`). Fails `409 TABLE_FULL` when seated players + pending invites already equal `max_players`. Seats one "Normal" bot (`is_bot = true`, random 4-digit `bot_code` unique per table) at the lowest free `seat_index` in `1..3` and broadcasts `table_updated`. Bots count as seats, so the host may start solo with 1–3 bots. |
| `POST /:tableId/kick` | `{ target_user_id: string }` | `{ lobby: TableLobby }` (`200`) | **Host only.** Allowed when `tables.status in ('waiting', 'match_finished')`. Cannot kick self (`400 CANNOT_KICK_HOST`). Sets target's `table_players.left_at = now()`. Broadcasts `player_kicked` to both `table:<tableId>` and `user:<targetUid>`, plus `table_updated` to `table:<tableId>`. Kicked guest immediately returns to Main Menu (🟢 Online). **Removing a bot** uses the same route with `target_user_id = "bot:XXXX"` (no `user:` broadcast). |
| `POST /:tableId/start` | `{}` | `{ lobby: TableLobby, player_view: MultiplayerPlayerView }` (`201`) | **Host only.** Requires `tables.status == 'waiting'` and `seatedPlayers.length >= 2` (`409 NOT_ENOUGH_PLAYERS`). Auto-cancels any remaining `pending` invites (broadcasting `invite_cancelled` to each). Computes `nextMatchNumber = (max(match_number) ?? 0) + 1` and preserves current seated `table_losses` (supporting restarts after an `aborted` match). Calls `createTableSession()` + `startFirstMatch()` from `_shared/game_rules/` using `crypto.getRandomValues` seed. Generates random UUID per seated player for `playerChannelSecrets`. Inserts `matches` (`state_version = 1`) + `match_private_states`, sets `tables.status = 'playing'`. Broadcasts `match_started` on `table:<tableId>` and `player_state_synced` on each player's `hand:<matchId>:<secret>`. |
| `POST /:tableId/play-again` | `{}` | `{ lobby: TableLobby, player_view: MultiplayerPlayerView }` (`201`) | **Host only.** Requires `tables.status == 'match_finished'` and `seatedPlayers.length >= 2` (bots count and stay seated, so Play Again keeps them). Rebuilds active `seats` and preserves cumulative `table_losses` strictly from currently seated `table_players` (`left_at is null`), resets `matchScores` to `0`, increments `match_number`, runs `createTableSession()` + `startFirstMatch()` (with previous winner leading if still seated), rotates fresh `playerChannelSecrets`, sets `tables.status = 'playing'`, broadcasts `match_started` + per-player `player_state_synced`. |
| `POST /:tableId/leave` | `{}` | `{ outcome: "left_lobby" \| "aborted_to_lobby" \| "table_closed" }` (`200`) | **Any seated player.** Behavior by role & status: <br>• **Host leaves (any status):** aborts active/paused match if any (not written to `match_history`), cancels pending invites, sets `tables.status = 'closed'`, marks ALL `table_players.left_at = now()`, broadcasts `table_closed` (`reason: 'host_left'`) to `table:<tableId>`. <br>• **Guest leaves during `waiting` or `match_finished`:** sets ONLY caller's `left_at = now()`, broadcasts `player_left` + `table_updated` to `table:<tableId>`. <br>• **Guest leaves during `playing` (`in_progress` or `paused`):** sets `matches.status = 'aborted'` (`aborted_reason = 'player_left'`, NOT written to `match_history`), sets ONLY caller's `left_at = now()`, transitions `tables.status = 'waiting'`, **keeps host and all other remaining guests seated**, broadcasts `match_aborted` + `table_updated` to `table:<tableId>`. |
| `POST /:tableId/close` | `{}` | `{ table_id: string, status: "closed" }` (`200`) | **Host only.** Aborts active/paused match if any (`aborted_reason = 'host_closed'`, not saved to `match_history`), cancels pending invites, marks ALL `table_players.left_at = now()`, sets `tables.status = 'closed'`, broadcasts `table_closed` (`reason: 'host_closed'`) to `table:<tableId>`. |

### 5.3 `game` Fat Function (`/functions/v1/game`)

| Method & Path | Request Payload (Zod) | Response `data` | Side Effects, Invariants & Realtime Broadcasts |
| --- | --- | --- | --- |
| `GET /:matchId/state` | — | `{ player_view: MultiplayerPlayerView }` (`200`) | **Active seated participant only.** Loads `matches` + `match_private_states`, builds `SanitizedPlayerView` for caller's seat, returns `player_view` including caller's `hand_channel_topic`. Authoritative fallback on reconnect or version mismatch. Also performs the lazy AFK check of the round-end Continue gate: if the deadline has passed it auto-confirms silent seats and deals the next round before building the view. |
| `POST /:matchId/play-turn` | `{ move_id: uuid, expected_version: int >= 1, cards: Card[] (min 1), declared_suit?: Suit }` | `MoveReceipt` (`200`) | **Active seated participant.** Checks idempotency (`match_moves.id == move_id` → returns `idempotentReplay: true`). Rejects if `status == 'paused'` (`409 MATCH_PAUSED`), `status != 'in_progress'` (`409`), or `state_version != expected_version` (`409 VERSION_CONFLICT` + `current_player_view`). Executes `applyTurn()` from `_shared/game_rules/`. Persists updated `matches` (`state_version + 1` with `WHERE state_version = expected_version`), `match_private_states`, and `match_moves`. If match ended (`±125`), updates `table_players.table_losses`, sets `tables.status = 'match_finished'`, and inserts a completed `public.match_history` record. Broadcasts `turn_resolved` (and `match_ended` if finished) on `table:<tableId>`, plus `player_state_synced` on every seated player's `hand:<matchId>:<secret>`. |
| `POST /:matchId/draw-card` | `{ move_id: uuid, expected_version: int >= 1 }` | `MoveReceipt` (`200`) | Same idempotency, pause, optimistic-lock, persist, history-on-finish, and broadcast pipeline as `play-turn`, calling `applyDrawCard()`. |
| `POST /:matchId/pass-turn` | `{ move_id: uuid, expected_version: int >= 1 }` | `MoveReceipt` (`200`) | Same idempotency, pause, optimistic-lock, persist, and broadcast pipeline as `play-turn`, calling `applyPassTurn()`. |
| `POST /:matchId/bot-move` | `{ expected_version: int >= 1 }` | `{ match_id, advanced: boolean, state_version, events: TurnEvent[], player_view: MultiplayerPlayerView }` (`200`) | **Active seated human** (`403 FORBIDDEN` otherwise, `404` unknown match). **Client-paced bot tick.** When the match is `in_progress`, `state_version == expected_version`, no round-continue gate is open and the active seat is a bot, the server picks one command with `chooseBotCommand()` (`_shared/game_rules/bot.ts`, seeded by `rngSeed` + `state_version`) and commits it through `commit_match_move` (`actor_user_id = null`) as its **own `state_version`** with the usual `turn_resolved` / `match_ended` / per-human `player_state_synced` broadcasts. Otherwise — and when a concurrent tick wins the OCC race — it returns `advanced: false` with the current view (never `409`). See §5.4. |
| `POST /:matchId/round/continue` | none (no body) | `{ match_id, state_version, events: TurnEvent[], player_view: MultiplayerPlayerView }` (`200`) | **Active seated participant** (`403 FORBIDDEN` otherwise, `404` unknown match). **Seat-based and idempotent:** confirms the caller's seat on the round-end gate (`MatchState.roundContinue`) via `confirmRoundContinue()`. `events` is empty when nothing changed (repeat confirm, or the round is already dealt). While `status == 'paused'` → `409 MATCH_PAUSED` + `current_player_view`. Commits through the same `commit_match_move` RPC (`FOR UPDATE` + `state_version` check) with `command_type = 'round_continue'`: every confirmation bumps `state_version` and is logged in `match_moves`; concurrent confirmations retry internally (up to 4 reloads) instead of surfacing `VERSION_CONFLICT`. Emits `round_continue_updated` on every confirmation change and `round_started` once all seated players confirmed and the next round is dealt (plus `player_state_synced` on every seat's hand topic). **AFK timeout:** `ROUND_CONTINUE_TIMEOUT_SECONDS = 60`; the backend stamps `roundContinue.deadlineAt` in the commit that ends the round. The trigger is lazy (no `pg_cron`): once `now >= deadline`, the next `POST round/continue` from any seat, or any `GET /:matchId/state`, auto-confirms every silent seat (`auto_confirmed_seat_indices`) and deals. A disconnect during the results screen follows the unchanged pause flow; if the pause outlasts the deadline, the round is dealt right after resume. **Bots** are confirmed in the same commit that opens the gate (`withBotRoundContinueConfirmations`), so the round is dealt as soon as every human confirmed. |
| `POST /:matchId/pause` | `{ disconnected_user_id: string }` | `{ match_id: string, status: "paused", pause_state: MatchPauseState }` (`200`) | **Idempotent; callable by any seated participant** when Presence reports another seated player missing past the 15s grace window. Verifies `disconnected_user_id` is an active seated **human** player of this match (bots never join Presence and cannot be paused: `400 VALIDATION_ERROR`) and `matches.status in ('in_progress', 'paused')`. Appends `disconnected_user_id` to `disconnected_user_ids` (deduped) via `set_match_player_connection` (row-locked). If transitioning from `in_progress`, sets `status = 'paused'`, `paused_at = now()`, `pause_expires_at = now() + interval '120 seconds'`; an existing pause keeps its original deadline. Broadcasts `match_paused` on `table:<tableId>`. |
| `POST /:matchId/resume` | `{}` | `{ resumed: boolean, player_view: MultiplayerPlayerView }` (`200`) | **Callable by a seated participant** upon network recovery or tapping Main Menu **Reconnect**. If match is already `aborted` or `finished`, returns `409 MATCH_NOT_PAUSED` (client follows table status). Removes caller's `user_id` from `disconnected_user_ids` via `set_match_player_connection` (row-locked, so a concurrent pause of another player is never lost). If `disconnected_user_ids` becomes empty, restores `matches.status = 'in_progress'`, clears `paused_at` & `pause_expires_at`, broadcasts `match_resumed` on `table:<tableId>`. Always returns caller's fresh `player_view` + `hand_channel_topic`. |
| `POST /:matchId/abort` | `{ reason: "user_decision" \| "disconnect_timeout" }` | `{ outcome: "aborted_to_lobby" \| "table_closed", lobby?: TableLobby }` (`200`) | **Callable by any remaining connected seated player (host OR guest)** while `matches.status == 'paused'`. Caller must NOT be in `disconnected_user_ids`. If `reason == 'disconnect_timeout'`, enforces `now() >= pause_expires_at` (`409 PAUSE_TIMEOUT_NOT_REACHED`). Marks `matches.status = 'aborted'` (NEVER inserted into `match_history`); all writes of either case commit atomically via `abort_paused_match`. <br>• **Case 1 — Host is disconnected (`host_user_id` in `disconnected_user_ids`):** sets `aborted_reason = 'host_disconnected'`, closes table (`tables.status = 'closed'`), marks ALL `table_players.left_at = now()`, broadcasts `table_closed` (`reason: 'host_disconnected'`) to `table:<tableId>`. <br>• **Case 2 — Only guest(s) disconnected:** sets `aborted_reason = reason == 'disconnect_timeout' ? 'disconnect_timeout' : 'guest_disconnected'`, marks ONLY `disconnected_user_ids` as `left_at = now()` in `table_players`, transitions `tables.status = 'waiting'`, **keeps host and all remaining connected guests seated in Lobby**, broadcasts `match_aborted` + `table_updated` on `table:<tableId>`. |

---

### 5.4 Server Bot Turns (Stage 10.5)

* **Decision:** `chooseBotCommand(session, seatIndex, rng)` in `_shared/game_rules/bot.ts` (pure, deterministic, single "Normal" level). It enumerates legal turns with the sequence validator and prefers, in order: emptying the hand (ideally on Jacks), «Bridge!» when its own leftover is cheap, dumping the highest penalty, playing more cards, and penalising the neighbour; Jacks are kept as wild cards (it draws first) unless they finish or nothing else fits. With no legal turn it draws once, then passes. It only uses public state plus its own hand. The Dart client has no bot: it never decides bot moves.
* **Trigger (client-paced tick):** whenever a human client's snapshot shows an in-progress, unpaused match, no Continue gate, and a bot as the active seat, it calls `POST /game/:matchId/bot-move` with its `state_version` — the **host after ~1 s**, every other human after ~3 s as a fallback (and again every ~3 s while the same version stays due). Each call commits at most one bot command with its own `state_version` and `turn_resolved`, so bot moves reach everyone paced ~1 s apart and animate exactly like human moves.
* **Why not chain bot moves inside the committing request:** that either commits all bot moves within milliseconds (clients would have to queue and hide state) or keeps an Edge Function sleeping between moves (long requests, timeouts, double work on retries). The tick keeps every request short (< 300 ms), reuses the `commit_match_move` row lock + `state_version` OCC (concurrent ticks from several clients collapse into one commit), and stops by itself when the humans are gone: a paused match is never ticked, so bots never "disconnect" and pause/abort remain human-only.
* **Continue gate:** bot seats are pre-confirmed when the gate opens; the 60 s AFK timeout only waits for humans.

## 6. WebSocket Protocol (Supabase Realtime)

Edge Functions push server-authoritative Broadcast events via the Supabase Realtime REST API (`POST ${SUPABASE_URL}/realtime/v1/api/broadcast` authenticated with the server secret key in `_shared/realtime/broadcaster.ts`, every message sent with `private: true`), avoiding WebSocket handshake overhead inside short-lived serverless invocations.

All four channel scopes are **private channels** (`RealtimeChannelConfig(private: true)` on the client). The client's Realtime socket carries a short-lived Supabase-signed token from `POST /profiles/realtime-token` (Supabase client `accessToken` callback, cached and renewed 10 minutes before expiry) and re-pushes it with `realtime.setAuth()` before every join and every 4 minutes, because private channels are re-authorized against the current JWT. Edge Function HTTP calls keep using the Firebase ID token. In `prod`, disable **Allow public access** in Dashboard → Realtime → Settings so only private channels can be joined.

**Client token gate & `Unauthorized` recovery:** a private channel is never joined without a Realtime token (without one `realtime_client` falls back to the anon apikey, RLS answers `Unauthorized`, and the client would rejoin forever). `RealtimeAuthGate` retries `POST /profiles/realtime-token` with backoff (`0.5 s`, `1 s`, `2 s`, `4 s`, `8 s`, `15 s`, then every `30 s`), applies the token with `realtime.setAuth(token)` and only then subscribes; joins run in the background, so callers are never blocked, and an expired cached token is never returned. A channel answering `Unauthorized` (also `InvalidJWTToken` / `Token has expired`) is handled per scope:

| Topic | Recovery |
| --- | --- |
| `presence:players`, `user:<userId>` | Remove the channel (stops the client's endless rejoin), drop the cached token, fetch a new one, `setAuth`, resubscribe — at most `3` times per session; the budget resets after a successful subscribe. |
| `table:<tableId>` | Same token refresh + resubscribe (`3` attempts) first. If still denied, the client emits the synthetic `realtime_channel_access_denied` event: the game resyncs (`POST /game/:matchId/resume`, falling back to `GET /game/:matchId/state`) and treats the player as removed only on `403 FORBIDDEN`, after which the table and hand channels are left. Otherwise the table channel keeps retrying in slow rounds (every `30 s`, max `10` rounds). |
| `hand:<matchId>:<secret>` | Bounded token refresh (`3` attempts), then the channel is left (a finished match's hand topic is legitimately denied). |

### 6.1 Channel Topology

| Topic Pattern | Mode | Who Subscribes | Lifecycle |
| --- | --- | --- | --- |
| `presence:players` | **Presence** | Every signed-in client | Joined immediately after `POST /profiles/ensure`; updated via `track()` whenever availability flips between `'online'` and `'in_table'`; untracked on Exit. |
| `user:<userId>` | **Broadcast** | Signed-in client (own `userId` only) | Joined on startup; receives incoming invites, invite cancellations, and kick notifications. |
| `table:<tableId>` | **Presence + Broadcast** | Seated players of `<tableId>` | Joined upon creating a table, accepting an invite, or reconnecting; tracks seat presence for disconnect detection and receives public lobby & gameplay events. |
| `hand:<matchId>:<secret>` | **Broadcast** | Single seated player owning `<secret>` | Joined upon receiving `hand_channel_topic` from `start`, `play-again`, `state`, or `resume`; receives private `player_state_synced` updates containing only that player's hand. |

**Channel authorization (`realtime.messages` RLS, `TO authenticated`):** policies delegate to `security definer` helpers in the unexposed `private` schema (`private.can_read_realtime_topic`, `private.can_write_realtime_topic`), which regex-validate topics before any `uuid` cast so malformed topics are denied rather than raising.

| Topic | Receive (`SELECT`) | Publish (`INSERT`) |
| --- | --- | --- |
| `presence:players` | Any signed-in player | Presence only |
| `user:<userId>` | Only when `userId` equals the JWT `sub` | Denied |
| `table:<tableId>` | Active seated players (`private.is_table_participant`) | Presence only, active seated players |
| `hand:<matchId>:<secret>` | Active seated player whose own `playerChannelSecrets[sub]` equals `<secret>` | Denied |

Broadcast `INSERT` is denied for every client topic; Edge Functions publish with the service role, which bypasses these policies.

### 6.2 Presence Payloads

#### `presence:players` (key = `userId`)
```json
{
  "user_id": "firebase_uid_abc123",
  "guest_code": "4821",
  "display_name": "Guest_4821",
  "availability": "online",
  "updated_at": "2026-12-08T18:00:00.000Z"
}
```
* `availability`: `"online"` (in Main Menu, available to invite) or `"in_table"` (currently seated in any lobby or match).

#### `table:<tableId>` (key = `userId`)
```json
{
  "user_id": "firebase_uid_abc123",
  "display_name": "Guest_4821",
  "seat_index": 1,
  "joined_at": "2026-12-08T18:01:00.000Z"
}
```

### 6.3 Broadcast Event Catalog

Every Broadcast message has the envelope `{ event, payload }` where `payload` always carries `sent_at` (ISO-8601 UTC):

#### Channel: `user:<userId>`

| Event | Payload Fields | Client Reaction |
| --- | --- | --- |
| `invite_received` | `{ invite: TableInvite, sent_at }` | Show Incoming Invite modal (`Accept` / `Decline`) if user is in Main Menu |
| `invite_cancelled` | `{ invite_id, table_id, sent_at }` | Dismiss Incoming Invite modal if open; show subtle info toast |
| `player_kicked` | `{ table_id, kicked_user_id, reason: "kicked_by_host", sent_at }` | Unsubscribe from `table:<tableId>`, navigate to `/menu`, update presence to `online`, show toast |

#### Channel: `table:<tableId>`

| Event | Payload Fields | Client Reaction |
| --- | --- | --- |
| `table_updated` | `{ lobby: TableLobby, sent_at }` | Refresh Lobby seats, pending invites, and `Start Game` enablement |
| `player_joined` | `{ table_id, player: SeatedPlayer, sent_at }` | Animate/show seated player in Lobby |
| `player_left` | `{ table_id, user_id, display_name, seat_index, sent_at }` | Remove player from Lobby; update open invite slots |
| `player_kicked` | `{ table_id, user_id, display_name, seat_index, sent_at }` | Kicked user returns to `/menu`; remaining players update Lobby |
| `invite_declined` | `{ table_id, invite_id, invitee_user_id, invitee_display_name, sent_at }` | Remove pending slot for host and show subtle notice |
| `table_closed` | `{ table_id, reason: "host_closed" \| "host_left" \| "host_disconnected", sent_at }` | Unsubscribe from table/hand channels, navigate ALL players to `/menu`, update presence to `online`, show reason toast |
| `match_started` | `{ table_id, match_id, match_number, state_version, started_at, sent_at }` | Transition from Lobby overlay to active Flame Game Table; call `GET /game/:matchId/state` to obtain `hand_channel_topic` and subscribe to `hand:<matchId>:<secret>` |
| `turn_resolved` | `{ match_id, table_id, state_version, move_id, actor_seat_index, events: TurnEvent[], sent_at }` | Trigger card flight/draw/penalty/Bridge! animations synced with private hand state (`actor_seat_index` may be a bot seat; bot moves use the same event) |
| `round_continue_updated` | `{ match_id, table_id, state_version, round_number, confirmed_seat_indices, pending_seat_indices, auto_confirmed_seat_indices, deadline_at, sent_at }` | Update the round results modal: `Waiting for: <names>` list and countdown from `deadline_at` |
| `round_started` | `{ match_id, table_id, state_version, round_number, starting_seat_index, sent_at }` | Hide the round results modal; the new hand arrives via `player_state_synced` |
| `match_paused` | `{ match_id, table_id, state_version, pause_state: MatchPauseState, sent_at }` | Lock gameplay input; display Paused Match overlay with `02:00` countdown + `End Game Now` button |
| `match_resumed` | `{ match_id, table_id, state_version, resumed_user_id, sent_at }` | Dismiss Paused Match overlay; resume gameplay input |
| `match_ended` | `{ match_id, table_id, state_version, match_number, reason, winner_seat_index, loser_seat_indices, final_match_scores, updated_table_losses, sent_at }` | Transition to Match Finished overlay (Host sees `Play Again` / `Close Table`; Guests wait or `Leave Table`) |
| `match_aborted` | `{ match_id, table_id, reason: MatchAbortReason, removed_user_ids: string[], lobby: TableLobby, sent_at }` | If caller is in `removed_user_ids` → navigate to `/menu` (`online`). Otherwise (host + remaining guests) → return to Lobby (`waiting`) with `lobby` state intact so host can invite new players or start with remaining seats |

#### Channel: `hand:<matchId>:<secret>`

| Event | Payload Fields | Client Reaction |
| --- | --- | --- |
| `player_state_synced` | `{ match_id, state_version, player_view: MultiplayerPlayerView, sent_at }` (human seats only; bots have no hand channel) | If `state_version > localVersion`, replace local `SanitizedPlayerView` (own hand + opponents' `cardCount`) and clear stale draft selection. If `state_version > localVersion + 1`, verify via `GET /game/:matchId/state`. |

---

## 7. Two-Tier Connection Resilience & Reconnect State Machine

### 7.1 Timeout Constants

| Constant | Value | Owner | Purpose |
| --- | --- | --- | --- |
| `SHORT_NETWORK_GRACE_MS` | `15_000` (15s) | Client | Tolerates brief unstable internet drops (Wi-Fi/LTE switch) with silent auto-reconnect; no pause trigger or menu eviction within 15s |
| `PAUSE_AUTO_TIMEOUT_MS` | `120_000` (120s / 2 min) | Backend (`pause_expires_at`) | Maximum pause wait before remaining players (or countdown expiry) auto-abort the match |
| `INVITE_TTL_MS` | `300_000` (5 min) | Backend (`expires_at`) | Automatic expiry for unanswered table invites |

### 7.2 Lifecycle Flow

```mermaid
stateDiagram-v2
    [*] --> InProgress: match_started
    InProgress --> ShortGrace: Socket / Presence flicker (< 15s)
    ShortGrace --> InProgress: Silent auto-reconnect within 15s
    ShortGrace --> Paused: Still disconnected >= 15s -> POST /game/:id/pause
    Paused --> InProgress: Dropped player reconnects -> POST /game/:id/resume
    Paused --> AbortedToLobby: Guest dropped + ("End Game Now" OR 120s timeout) -> POST /game/:id/abort
    Paused --> TableClosed: Host dropped + ("End Game Now" OR 120s timeout) -> POST /game/:id/abort
    InProgress --> AbortedToLobby: Guest taps Leave Table -> POST /tables/:id/leave
    InProgress --> TableClosed: Host closes/leaves -> POST /tables/:id/close or leave
    InProgress --> Finished: Score > +125 or < -125 -> match_history saved
    Finished --> InProgress: Host taps Play Again -> POST /tables/:id/play-again
    Finished --> TableClosed: Host taps Close Table -> POST /tables/:id/close
```

### 7.3 Step-by-Step Reconnect & Abort Scenarios

1. **Short unstable network (`< 15s`):**
   * Disconnected client sees a subtle non-blocking `Reconnecting...` banner inside the Game Table and attempts automatic WebSocket reconnect.
   * Remaining clients wait `15 seconds` after receiving a Presence `leave` on `table:<tableId>` before calling `POST /game/:matchId/pause`. If the player re-appears in Presence within `15s`, gameplay continues uninterrupted (reconnected client calls `GET /game/:matchId/state` to catch any missed turn).
2. **Long disconnect (`>= 15s`):**
   * Remaining connected client(s) call `POST /game/:matchId/pause` (idempotent). Server sets `status = 'paused'`, `pause_expires_at = paused_at + 120s`, and broadcasts `match_paused`.
   * Disconnected client (once offline past the 15s grace window) falls back to **Main Menu** showing an offline/reconnecting status. When connectivity returns (same persistent Firebase UID), `GET /tables/current` detects `activeMatch.canReconnect == true` and surfaces the contextual **`Reconnect`** button (plus a direct **`Leave Match`** / **`Exit`** option).
   * Tapping **`Reconnect`** calls `POST /game/:matchId/resume`, re-joins `table:<tableId>` Presence and `hand:<matchId>:<secret>`, and restores the exact table scene.
   * Tapping **`Leave Match`** or **`Exit`** from Main Menu while seated calls `POST /tables/:tableId/leave`, ending the wait for other players immediately.
3. **Full app kill / restart:**
   * Killing and reopening the app restores the **same** Firebase Anonymous UID (`Guest_XXXX`). If the match is still paused, `GET /tables/current` returns it and the Main Menu shows **`Reconnect`**; otherwise remaining players tap **`End Game Now`** or let the **2-minute (`120s`) timer** expire.
   * If the player is still seated at a table without a live match (e.g. a waiting lobby), the Main Menu offers **`Return to Table`** instead of `Create Table`, so the seat can be resumed or left rather than blocking `POST /tables` with `409 ALREADY_IN_TABLE`.
4. **Post-Abort Destination Rules:**
   * **Guest departed/disconnected:** Only that guest is removed from `table_players`. The **host and all other remaining guests stay seated** at the table (`tables.status = 'waiting'`). Host can invite replacement player(s), kick a guest, start a new match (if `>= 2` seated), or close the table.
   * **Host departed/disconnected:** Table transitions to `closed`. All seated players return to Main Menu (`online`).

---

## 8. Backend Implementation Module Blueprint (`supabase/functions/`)

Exact Clean Architecture layout for implementing Stage 7 (all files `<= 300` lines soft / `<= 400` hard; `index.ts <= 150` lines; every function registered in `supabase/functions/deno.json` `"workspace"` and `supabase/config.jsonc`):

```text
supabase/functions/
├── deno.json                         # Workspace: ["./health", "./profiles", "./tables", "./game"]
├── _shared/
│   ├── auth/
│   │   ├── firebase_jwt.ts           # Existing RS256 JWKS verifier
│   │   └── guard.ts                  # Hono middleware extracting verified FirebaseAuthUser
│   ├── config/
│   │   └── env.ts                    # Zod-validated env reader (SUPABASE_URL, keys, FIREBASE_PROJECT_ID)
│   ├── errors/
│   │   └── result.ts                 # Result<T, E>, BackendError, HTTP status mapper
│   ├── http/
│   │   ├── cors.ts                   # Shared CORS headers + OPTIONS handler
│   │   └── response.ts               # okJson / errorJson envelope builders
│   ├── realtime/
│   │   └── broadcaster.ts            # Thin HTTP client for POST /realtime/v1/api/broadcast
│   ├── supabase/
│   │   ├── database.types.ts         # Generated Postgres types
│   │   └── clients.ts                # Typed Supabase admin client factory
│   └── game_rules/                   # Existing pure TS Street Bridge rules engine
├── profiles/
│   ├── deno.json
│   ├── index.ts                      # Hono routes: POST /ensure, GET /search, GET /nickname-available, POST /register, GET /history-count, POST /merge-guest
│   ├── domain/
│   │   ├── entities/profile.ts
│   │   ├── repositories/profile_repository.ts
│   │   └── usecases/
│   │       ├── ensure_guest_profile_use_case.ts
│   │       └── search_players_use_case.ts
│   └── data/
│       ├── dtos/profile_dto.ts
│       └── repositories/supabase_profile_repository.ts
├── tables/
│   ├── deno.json
│   ├── index.ts                      # Hono routes for lobby, invites, kick, start, play-again, leave, close
│   ├── domain/
│   │   ├── entities/table.ts
│   │   ├── repositories/table_repository.ts
│   │   └── usecases/
│   │       ├── create_table_use_case.ts
│   │       ├── get_current_session_use_case.ts
│   │       ├── invite_player_use_case.ts
│   │       ├── cancel_invite_use_case.ts
│   │       ├── respond_invite_use_case.ts
│   │       ├── kick_player_use_case.ts      # also removes bots (`bot:XXXX`)
│   │       ├── add_bot_use_case.ts
│   │       ├── start_match_use_case.ts
│   │       ├── play_again_use_case.ts
│   │       └── leave_or_close_table_use_case.ts
│   └── data/
│       ├── dtos/table_dto.ts
│       └── repositories/supabase_table_repository.ts
└── game/
    ├── deno.json
    ├── index.ts                      # Hono routes: state, play-turn, draw-card, pass-turn, round/continue, pause, resume, abort
    ├── domain/
    │   ├── entities/match.ts
    │   ├── repositories/game_repository.ts
    │   └── usecases/
    │       ├── get_match_state_use_case.ts
    │       ├── submit_move_use_case.ts
    │       ├── play_bot_move_use_case.ts    # client-paced bot tick (§5.4)
    │       ├── continue_round_use_case.ts
    │       ├── pause_match_use_case.ts
    │       ├── resume_match_use_case.ts
    │       └── abort_match_use_case.ts
    └── data/
        ├── dtos/match_dto.ts
        └── repositories/supabase_game_repository.ts
```

### Required Backend Verification Tests (`Deno.test`)
1. **Unit tests (pure `domain/usecases/` with in-memory fake repositories):**
   * Unique `Guest_XXXX` collision retry and digit search filtering.
   * Table lifecycle: create, single-active-table enforcement, invite 1→2→3 players, expire/cancel/decline/accept, host kick, minimum 2 players start, play again preserving `tableLosses`.
   * Gameplay concurrency: `expected_version` conflict (`409` + latest view), `move_id` idempotent replay, `MATCH_PAUSED` rejection.
   * Bots: legal/deterministic `chooseBotCommand` (property test over full bot-only matches), add/remove bot (host only, `TABLE_FULL` with pending invites, unique codes), solo start + Play Again keep bots, bot tick (one commit per call, stale/raced/paused no-ops, human-turn no-op), bot Continue pre-confirmation, humans-only `match_history` with `with_bots`.
   * Pause/reconnect/abort matrix: 120s timeout validation, guest disconnect returning host + remaining guests to Lobby, host disconnect closing table for everyone, `match_history` written ONLY on `±125` finish (never on abort).
2. **Transport tests (`app.fetch` on Hono apps):**
   * CORS `OPTIONS` preflight, invalid/missing JWT `401`, Zod invalid body `400`, status code mapping.
3. **Local Docker integration check:**
   * `./scripts/supabase-dev-reset.sh`, `npx --yes supabase db advisors` (0 issues), `./scripts/supabase-dev-functions.sh`, live `curl` / Deno integration check across all 3 functions, `./scripts/verify-backend.sh`.
