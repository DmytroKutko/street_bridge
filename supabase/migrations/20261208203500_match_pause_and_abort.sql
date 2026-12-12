-- Street Bridge delta migration: disconnect pause/abort lifecycle,
-- lossless move replay events, and atomic move-commit RPC for Edge Functions.

-- =============================================================================
-- 1. Extend matches for disconnect pause & abort lifecycle
-- =============================================================================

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

-- =============================================================================
-- 2. Store resolved TurnEvents on match_moves for lossless idempotent replays
-- =============================================================================

alter table public.match_moves
  add column if not exists result_events jsonb not null default '[]'::jsonb;

-- =============================================================================
-- 3. Service-role-only atomic move commit RPC (optimistic lock + state split)
-- =============================================================================

create or replace function public.commit_match_move(
  p_match_id uuid,
  p_table_id uuid,
  p_expected_version integer,
  p_move_id uuid,
  p_actor_user_id text,
  p_actor_seat_index smallint,
  p_command_type text,
  p_command_payload jsonb,
  p_result_events jsonb,
  p_next_public_state jsonb,
  p_next_private_state jsonb,
  p_next_match_status text,
  p_winner_seat_index smallint default null,
  p_updated_table_losses jsonb default null,
  p_history_participant_ids text[] default null,
  p_history_summary jsonb default null
)
returns table (
  committed boolean,
  current_version integer,
  current_status text
)
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_version integer;
  v_status text;
  v_next_version integer;
begin
  select m.state_version, m.status
    into v_version, v_status
  from public.matches m
  where m.id = p_match_id
    and m.table_id = p_table_id
  for update;

  if not found then
    return query select false, null::integer, null::text;
    return;
  end if;

  if v_status <> 'in_progress' or v_version <> p_expected_version then
    return query select false, v_version, v_status;
    return;
  end if;

  v_next_version := p_expected_version + 1;

  update public.matches
  set
    state_version = v_next_version,
    status = p_next_match_status,
    public_state = p_next_public_state,
    last_move_id = p_move_id,
    winner_seat_index = p_winner_seat_index,
    finished_at = case
      when p_next_match_status = 'finished' then now()
      else finished_at
    end
  where id = p_match_id;

  update public.match_private_states
  set private_state = p_next_private_state
  where match_id = p_match_id;

  insert into public.match_moves (
    id,
    match_id,
    state_version,
    actor_user_id,
    actor_seat_index,
    command_type,
    command_payload,
    result_events
  ) values (
    p_move_id,
    p_match_id,
    v_next_version,
    p_actor_user_id,
    p_actor_seat_index,
    p_command_type,
    p_command_payload,
    coalesce(p_result_events, '[]'::jsonb)
  );

  if p_next_match_status = 'finished' then
    update public.tables
    set status = 'match_finished'
    where id = p_table_id;

    if p_updated_table_losses is not null then
      update public.table_players tp
      set table_losses = (p_updated_table_losses ->> tp.seat_index::text)::integer
      where tp.table_id = p_table_id
        and tp.left_at is null
        and p_updated_table_losses ? tp.seat_index::text;
    end if;

    if p_history_participant_ids is not null and p_history_summary is not null then
      insert into public.match_history (
        table_id,
        match_id,
        participant_user_ids,
        summary,
        finished_at
      ) values (
        p_table_id,
        p_match_id,
        p_history_participant_ids,
        p_history_summary,
        now()
      );
    end if;
  end if;

  return query select true, v_next_version, p_next_match_status;
end;
$$;

revoke all on function public.commit_match_move(
  uuid,
  uuid,
  integer,
  uuid,
  text,
  smallint,
  text,
  jsonb,
  jsonb,
  jsonb,
  jsonb,
  text,
  smallint,
  jsonb,
  text[],
  jsonb
) from public, anon, authenticated;

grant execute on function public.commit_match_move(
  uuid,
  uuid,
  integer,
  uuid,
  text,
  smallint,
  text,
  jsonb,
  jsonb,
  jsonb,
  jsonb,
  text,
  smallint,
  jsonb,
  text[],
  jsonb
) to service_role;
