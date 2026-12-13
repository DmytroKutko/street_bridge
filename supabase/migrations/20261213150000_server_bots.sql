-- =============================================================================
-- Server-side bots (`Bot_XXXX`).
--
-- Bots are seats without a Firebase profile: `table_players.user_id` is null,
-- `is_bot` is true and `bot_code` holds the 4-digit code (unique per table).
-- Edge Functions address them by the synthetic id `bot:XXXX`. Bot moves are
-- logged in `match_moves` with `actor_user_id = null` / `actor_is_bot = true`.
-- Bots never own history: `match_history.participant_user_ids` lists humans
-- only (a solo host + bots match has a single participant), and the generated
-- `with_bots` column marks casual bot matches for the history badge and for
-- excluding them from ranked play/rating later.
-- =============================================================================

-- 1. Bot seats -----------------------------------------------------------------

alter table public.table_players
  alter column user_id drop not null,
  add column is_bot boolean not null default false,
  add column bot_code text check (bot_code ~ '^[0-9]{4}$');

alter table public.table_players
  add constraint table_players_bot_identity_check
    check (
      (is_bot and user_id is null and bot_code is not null)
      or (not is_bot and user_id is not null and bot_code is null)
    );

create unique index table_players_active_bot_code_uidx
  on public.table_players (table_id, bot_code)
  where (left_at is null and is_bot);

-- 2. Bot moves -----------------------------------------------------------------

alter table public.match_moves
  alter column actor_user_id drop not null,
  add column actor_is_bot boolean not null default false;

alter table public.match_moves
  add constraint match_moves_actor_identity_check
    check (actor_is_bot = (actor_user_id is null));

-- 3. History: humans only, flagged when bots took part -------------------------

alter table public.match_history
  drop constraint if exists match_history_participant_user_ids_check;

alter table public.match_history
  add constraint match_history_participant_user_ids_check
    check (cardinality(participant_user_ids) between 1 and 4);

alter table public.match_history
  add column with_bots boolean generated always as (
    coalesce((summary ->> 'with_bots')::boolean, false)
  ) stored;

-- 4. Move commit RPC: same signature, `p_actor_user_id = null` means a bot ------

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
    actor_is_bot,
    actor_seat_index,
    command_type,
    command_payload,
    result_events
  ) values (
    p_move_id,
    p_match_id,
    v_next_version,
    p_actor_user_id,
    p_actor_user_id is null,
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
  uuid, uuid, integer, uuid, text, smallint, text, jsonb, jsonb, jsonb, jsonb,
  text, smallint, jsonb, text[], jsonb
) from public, anon, authenticated;

grant execute on function public.commit_match_move(
  uuid, uuid, integer, uuid, text, smallint, text, jsonb, jsonb, jsonb, jsonb,
  text, smallint, jsonb, text[], jsonb
) to service_role;
