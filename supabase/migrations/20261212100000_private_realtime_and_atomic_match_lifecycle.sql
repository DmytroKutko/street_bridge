-- Street Bridge delta migration: private Realtime channel authorization
-- (RLS on realtime.messages) and atomic, row-locked match lifecycle RPCs
-- for disconnect pause/resume and paused-match aborts.

-- =============================================================================
-- 1. Realtime Authorization helpers (private schema, never exposed via PostgREST)
-- =============================================================================

-- Topic shapes accepted by Street Bridge private channels.
--   presence:players                 -> global online presence (any signed-in player)
--   user:<firebase uid>              -> personal invite / kick notifications
--   table:<table uuid>               -> table lobby + gameplay events and seat presence
--   hand:<match uuid>:<secret uuid>  -> one player's private hand sync

create or replace function private.can_read_realtime_topic(p_topic text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_sub text := (select auth.jwt()) ->> 'sub';
  v_uuid_re constant text :=
    '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
  v_match_id uuid;
  v_secret text;
begin
  if v_sub is null or p_topic is null then
    return false;
  end if;

  if p_topic = 'presence:players' then
    return true;
  end if;

  if p_topic = 'user:' || v_sub then
    return true;
  end if;

  -- Regex-validate before casting so malformed topics deny instead of raising.
  if p_topic ~* ('^table:' || v_uuid_re || '$') then
    return private.is_table_participant(substring(p_topic from 7)::uuid);
  end if;

  if p_topic ~* ('^hand:' || v_uuid_re || ':' || v_uuid_re || '$') then
    v_match_id := split_part(p_topic, ':', 2)::uuid;
    v_secret := lower(split_part(p_topic, ':', 3));
    -- The secret must be the caller's own per-match hand secret, and the caller
    -- must still be seated at the match's table (kicked/left players lose access).
    return exists (
      select 1
      from public.matches m
      join public.match_private_states mps on mps.match_id = m.id
      where m.id = v_match_id
        and private.is_table_participant(m.table_id)
        and lower(mps.private_state -> 'playerChannelSecrets' ->> v_sub) = v_secret
    );
  end if;

  return false;
end;
$$;

create or replace function private.can_write_realtime_topic(
  p_topic text,
  p_extension text
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_sub text := (select auth.jwt()) ->> 'sub';
begin
  -- Clients may only publish Presence; every Broadcast event is server-authored
  -- (Edge Functions use the service role, which bypasses these policies).
  if v_sub is null or p_topic is null or p_extension is distinct from 'presence' then
    return false;
  end if;

  if p_topic = 'presence:players' then
    return true;
  end if;

  if p_topic ~* '^table:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return private.is_table_participant(substring(p_topic from 7)::uuid);
  end if;

  return false;
end;
$$;

revoke execute on function private.can_read_realtime_topic(text) from public, anon;
revoke execute on function private.can_write_realtime_topic(text, text) from public, anon;
grant execute on function private.can_read_realtime_topic(text) to authenticated, service_role;
grant execute on function private.can_write_realtime_topic(text, text) to authenticated, service_role;

-- =============================================================================
-- 2. RLS policies on realtime.messages (evaluated when joining private channels)
-- =============================================================================

create policy "Players can receive authorized Street Bridge channels"
  on realtime.messages
  for select
  to authenticated
  using ((select private.can_read_realtime_topic(realtime.topic())));

create policy "Players can track presence on authorized Street Bridge channels"
  on realtime.messages
  for insert
  to authenticated
  with check (
    (select private.can_write_realtime_topic(realtime.topic(), extension))
  );

-- =============================================================================
-- 3. Atomic paused-match abort (service role only)
-- =============================================================================

-- Aborts a paused match and either closes the table (host disconnected) or
-- returns remaining players to the waiting lobby, in a single transaction.
-- Takes the same `matches` row lock as `commit_match_move` / connection updates
-- so concurrent resume/abort calls serialize instead of leaving a half-closed table.
create or replace function public.abort_paused_match(
  p_match_id uuid,
  p_table_id uuid,
  p_aborted_reason text,
  p_close_table boolean,
  p_removed_user_ids text[],
  p_now timestamptz
)
returns boolean
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_status text;
begin
  select m.status
    into v_status
  from public.matches m
  where m.id = p_match_id
    and m.table_id = p_table_id
  for update;

  if not found or v_status <> 'paused' then
    return false;
  end if;

  update public.matches
  set
    status = 'aborted',
    aborted_reason = p_aborted_reason,
    finished_at = p_now,
    paused_at = null,
    pause_expires_at = null
  where id = p_match_id;

  if p_close_table then
    update public.tables
    set status = 'closed'
    where id = p_table_id;

    update public.table_players
    set left_at = p_now
    where table_id = p_table_id
      and left_at is null;

    update public.table_invites
    set status = 'cancelled', responded_at = p_now
    where table_id = p_table_id
      and status = 'pending';
  else
    if coalesce(cardinality(p_removed_user_ids), 0) > 0 then
      update public.table_players
      set left_at = p_now
      where table_id = p_table_id
        and left_at is null
        and user_id = any(p_removed_user_ids);
    end if;

    update public.tables
    set status = 'waiting'
    where id = p_table_id;
  end if;

  return true;
end;
$$;

revoke all on function public.abort_paused_match(
  uuid, uuid, text, boolean, text[], timestamptz
) from public, anon, authenticated;

grant execute on function public.abort_paused_match(
  uuid, uuid, text, boolean, text[], timestamptz
) to service_role;

-- =============================================================================
-- 4. Atomic disconnect / reconnect bookkeeping (service role only)
-- =============================================================================

-- Adds (p_connected = false) or removes (p_connected = true) a player from
-- `disconnected_user_ids` under a row lock, transitioning in_progress <-> paused.
-- A fresh pause starts the deadline at p_now; an existing pause keeps its
-- original deadline. Returns no row when the match is finished/aborted.
create or replace function public.set_match_player_connection(
  p_match_id uuid,
  p_user_id text,
  p_connected boolean,
  p_now timestamptz,
  p_pause_timeout_seconds integer
)
returns table (
  previous_status text,
  was_disconnected boolean,
  current_status text
)
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_status text;
  v_disconnected text[];
  v_paused_at timestamptz;
  v_expires_at timestamptz;
  v_was_disconnected boolean;
  v_next_disconnected text[];
  v_next_status text;
begin
  select m.status, m.disconnected_user_ids, m.paused_at, m.pause_expires_at
    into v_status, v_disconnected, v_paused_at, v_expires_at
  from public.matches m
  where m.id = p_match_id
  for update;

  if not found or v_status not in ('in_progress', 'paused') then
    return;
  end if;

  v_was_disconnected := p_user_id = any(v_disconnected);

  if p_connected then
    v_next_disconnected := array_remove(v_disconnected, p_user_id);
    if v_status = 'paused' and cardinality(v_next_disconnected) = 0 then
      v_next_status := 'in_progress';
      v_paused_at := null;
      v_expires_at := null;
    else
      v_next_status := v_status;
    end if;
  else
    v_next_disconnected := case
      when v_was_disconnected then v_disconnected
      else array_append(v_disconnected, p_user_id)
    end;
    v_next_status := 'paused';
    if v_status <> 'paused' or v_paused_at is null or v_expires_at is null then
      v_paused_at := p_now;
      v_expires_at := p_now + make_interval(secs => p_pause_timeout_seconds);
    end if;
  end if;

  update public.matches m
  set
    disconnected_user_ids = v_next_disconnected,
    status = v_next_status,
    paused_at = v_paused_at,
    pause_expires_at = v_expires_at
  where m.id = p_match_id;

  return query select v_status, v_was_disconnected, v_next_status;
end;
$$;

revoke all on function public.set_match_player_connection(
  uuid, text, boolean, timestamptz, integer
) from public, anon, authenticated;

grant execute on function public.set_match_player_connection(
  uuid, text, boolean, timestamptz, integer
) to service_role;
