-- Street Bridge initial database schema, indexes, and Row Level Security.
-- User IDs are stored as `text` (Firebase Auth UIDs are non-UUID strings),
-- and RLS policies authorize against `(select auth.jwt() ->> 'sub')`.

-- =============================================================================
-- 1. Private helper schema (never exposed via PostgREST api.schemas)
-- =============================================================================

create schema if not exists private;

revoke all on schema private from public;
grant usage on schema private to authenticated, service_role;

create or replace function private.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- =============================================================================
-- 2. Tables
-- =============================================================================

-- Public guest profiles with server-guaranteed unique 4-digit Guest_XXXX codes.
create table public.profiles (
  user_id text primary key check (char_length(user_id) between 1 and 128),
  guest_code text not null unique check (guest_code ~ '^[0-9]{4}$'),
  display_name text not null unique check (display_name = 'Guest_' || guest_code),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index profiles_guest_code_pattern_idx
  on public.profiles (guest_code text_pattern_ops);

create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function private.touch_updated_at();

-- Private invite-only game tables (2 to 4 human players in MVP).
create table public.tables (
  id uuid primary key default gen_random_uuid(),
  host_user_id text not null references public.profiles(user_id) on delete restrict,
  status text not null default 'waiting'
    check (status in ('waiting', 'playing', 'match_finished', 'closed')),
  max_players smallint not null default 4 check (max_players between 2 and 4),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index tables_host_user_id_idx on public.tables (host_user_id);
create index tables_active_status_idx on public.tables (status)
  where (status <> 'closed');

create trigger tables_touch_updated_at
  before update on public.tables
  for each row execute function private.touch_updated_at();

-- Seated human players per table, tracking cumulative tableLosses across matches.
create table public.table_players (
  id uuid primary key default gen_random_uuid(),
  table_id uuid not null references public.tables(id) on delete cascade,
  user_id text not null references public.profiles(user_id) on delete restrict,
  seat_index smallint not null check (seat_index between 0 and 3),
  table_losses integer not null default 0 check (table_losses >= 0),
  joined_at timestamptz not null default now(),
  left_at timestamptz
);

create index table_players_table_id_idx on public.table_players (table_id);
create index table_players_user_id_idx on public.table_players (user_id);

-- Enforce unique active seat per table and at most one active table per player.
create unique index table_players_active_seat_uidx
  on public.table_players (table_id, seat_index)
  where (left_at is null);

create unique index table_players_active_table_user_uidx
  on public.table_players (table_id, user_id)
  where (left_at is null);

create unique index table_players_single_active_table_uidx
  on public.table_players (user_id)
  where (left_at is null);

-- Persistent invite records paired with Realtime Broadcast delivery to user:<uid>.
create table public.table_invites (
  id uuid primary key default gen_random_uuid(),
  table_id uuid not null references public.tables(id) on delete cascade,
  inviter_user_id text not null references public.profiles(user_id) on delete restrict,
  invitee_user_id text not null references public.profiles(user_id) on delete restrict,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled', 'expired')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  expires_at timestamptz not null default (now() + interval '5 minutes'),
  constraint table_invites_no_self_invite check (inviter_user_id <> invitee_user_id)
);

create index table_invites_table_id_idx on public.table_invites (table_id);
create index table_invites_inviter_user_id_idx on public.table_invites (inviter_user_id);
create index table_invites_invitee_user_id_idx on public.table_invites (invitee_user_id);
create index table_invites_pending_invitee_idx
  on public.table_invites (invitee_user_id, created_at desc)
  where (status = 'pending');

create unique index table_invites_pending_unique_uidx
  on public.table_invites (table_id, invitee_user_id)
  where (status = 'pending');

-- Authoritative public match state with optimistic concurrency version (`state_version`).
create table public.matches (
  id uuid primary key default gen_random_uuid(),
  table_id uuid not null references public.tables(id) on delete cascade,
  match_number integer not null check (match_number >= 1),
  status text not null default 'in_progress'
    check (status in ('in_progress', 'finished')),
  state_version integer not null default 1 check (state_version >= 1),
  public_state jsonb not null,
  last_move_id uuid,
  winner_seat_index smallint check (winner_seat_index between 0 and 3),
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  constraint matches_table_match_number_unique unique (table_id, match_number)
);

create index matches_table_id_idx on public.matches (table_id);

-- Strict anti-cheat table holding deck order and all hidden hands.
-- RLS is enabled with ZERO client policies so only Edge Functions (admin client) can read/write.
create table public.match_private_states (
  match_id uuid primary key references public.matches(id) on delete cascade,
  private_state jsonb not null,
  updated_at timestamptz not null default now()
);

create trigger match_private_states_touch_updated_at
  before update on public.match_private_states
  for each row execute function private.touch_updated_at();

-- Idempotent gameplay move ledger (`id` is the client-generated `move_id` UUID).
create table public.match_moves (
  id uuid primary key,
  match_id uuid not null references public.matches(id) on delete cascade,
  state_version integer not null check (state_version >= 1),
  actor_user_id text not null references public.profiles(user_id) on delete restrict,
  actor_seat_index smallint not null check (actor_seat_index between 0 and 3),
  command_type text not null check (command_type in ('play_turn', 'draw_card', 'pass_turn')),
  command_payload jsonb not null,
  created_at timestamptz not null default now(),
  constraint match_moves_match_version_unique unique (match_id, state_version)
);

create index match_moves_match_id_idx on public.match_moves (match_id);
create index match_moves_actor_user_id_idx on public.match_moves (actor_user_id);

-- Completed match/session history summaries queryable by participants.
create table public.match_history (
  id uuid primary key default gen_random_uuid(),
  table_id uuid not null references public.tables(id) on delete cascade,
  match_id uuid references public.matches(id) on delete set null,
  participant_user_ids text[] not null check (cardinality(participant_user_ids) between 2 and 4),
  summary jsonb not null,
  finished_at timestamptz not null default now()
);

create index match_history_table_id_idx on public.match_history (table_id);
create index match_history_match_id_idx on public.match_history (match_id);
create index match_history_participants_gin_idx
  on public.match_history using gin (participant_user_ids);

-- =============================================================================
-- 3. Private RLS Helper Functions (non-recursive membership checks)
-- =============================================================================

create or replace function private.is_table_participant(target_table_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.table_players tp
    where tp.table_id = target_table_id
      and tp.user_id = ((select auth.jwt()) ->> 'sub')
      and tp.left_at is null
  );
$$;

revoke execute on function private.is_table_participant(uuid) from public, anon;
grant execute on function private.is_table_participant(uuid) to authenticated, service_role;

-- =============================================================================
-- 4. Row Level Security Policies
-- =============================================================================

alter table public.profiles enable row level security;
alter table public.tables enable row level security;
alter table public.table_players enable row level security;
alter table public.table_invites enable row level security;
alter table public.matches enable row level security;
alter table public.match_private_states enable row level security;
alter table public.match_moves enable row level security;
alter table public.match_history enable row level security;

-- profiles: signed-in players can browse/search public Guest_XXXX codes for inviting.
-- Writes are performed exclusively by Edge Functions to enforce unique Guest_XXXX assignment.
create policy "Authenticated users can view guest profiles"
  on public.profiles
  for select
  to authenticated
  using (((select auth.jwt()) ->> 'sub') is not null);

-- tables: visible to host, active seated participants, or players with a pending invite.
create policy "Table participants and invitees can view table"
  on public.tables
  for select
  to authenticated
  using (
    host_user_id = ((select auth.jwt()) ->> 'sub')
    or (select private.is_table_participant(id))
    or exists (
      select 1
      from public.table_invites ti
      where ti.table_id = tables.id
        and ti.invitee_user_id = ((select auth.jwt()) ->> 'sub')
        and ti.status = 'pending'
    )
  );

-- table_players: visible to the player themselves and active co-participants at the same table.
create policy "Table participants can view seated players"
  on public.table_players
  for select
  to authenticated
  using (
    user_id = ((select auth.jwt()) ->> 'sub')
    or (select private.is_table_participant(table_id))
  );

-- table_invites: visible only to the inviter or invitee.
create policy "Inviter and invitee can view invites"
  on public.table_invites
  for select
  to authenticated
  using (
    inviter_user_id = ((select auth.jwt()) ->> 'sub')
    or invitee_user_id = ((select auth.jwt()) ->> 'sub')
  );

-- matches: sanitized public_state is visible only to active table participants.
create policy "Table participants can view match public state"
  on public.matches
  for select
  to authenticated
  using ((select private.is_table_participant(table_id)));

-- match_private_states: intentionally ZERO client policies (Edge Functions admin client only).

-- match_moves: visible only to active table participants.
create policy "Table participants can view match moves"
  on public.match_moves
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.matches m
      where m.id = match_moves.match_id
        and (select private.is_table_participant(m.table_id))
    )
  );

-- match_history: visible only to players who participated in the recorded match/session.
create policy "Participants can view their own match history"
  on public.match_history
  for select
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = any(participant_user_ids));
