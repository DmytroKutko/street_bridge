-- Stage 10.0: registered accounts (email/password, Google, Apple) next to
-- anonymous guests, plus a one-time import of a guest's match history into a
-- registered account.
--
-- Every profile keeps its unique 4-digit `guest_code` so registered players
-- stay findable through the invite digit search.

-- =============================================================================
-- 1. Account type, merge bookkeeping and nickname rules
-- =============================================================================

alter table public.profiles
  add column account_type text not null default 'guest',
  add column merged_into_user_id text null
    references public.profiles(user_id) on delete restrict,
  add column merged_at timestamptz null;

alter table public.profiles
  add constraint profiles_account_type_check
    check (account_type in ('guest', 'registered')),
  add constraint profiles_merged_into_not_self_check
    check (merged_into_user_id <> user_id),
  -- Only a guest can be folded into another account; a registered profile is a merge target.
  add constraint profiles_merged_only_guest_check
    check (merged_into_user_id is null or account_type = 'guest'),
  add constraint profiles_merged_at_consistency_check
    check ((merged_into_user_id is null) = (merged_at is null));

-- Covers the self-referencing foreign key (unindexed FK advisor).
create index profiles_merged_into_user_id_idx
  on public.profiles (merged_into_user_id);

-- The initial schema pinned every display name to `Guest_<guest_code>`.
alter table public.profiles drop constraint profiles_check;

-- Registered nicknames: 3-16 latin letters, digits or underscores. The
-- `Guest_` / `Bot_` prefixes stay reserved so a nickname can never pose as a
-- guest or a bot seat.
alter table public.profiles
  add constraint profiles_display_name_check
    check (
      (account_type = 'guest' and display_name = 'Guest_' || guest_code)
      or (
        account_type = 'registered'
        and display_name ~ '^[A-Za-z0-9_]{3,16}$'
        and display_name !~* '^(guest|bot)_'
      )
    );

-- Nicknames are unique case-insensitively; this supersedes the case-sensitive
-- unique constraint from the initial schema.
alter table public.profiles drop constraint profiles_display_name_key;
create unique index profiles_display_name_lower_key
  on public.profiles (lower(display_name));

-- =============================================================================
-- 2. One-time guest history import (service role only)
-- =============================================================================

-- Moves a guest's match history into a registered account in one transaction
-- and marks the guest as merged. Business outcomes are returned as
-- `{"status": ..., "moved_matches": n}` instead of exceptions so the Edge
-- Function can map them to stable API error codes:
--   account_not_registered | nothing_to_merge | guest_not_guest |
--   already_merged | merged_elsewhere | merged
create or replace function public.merge_guest_into_account(
  p_guest_user_id text,
  p_account_user_id text
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_guest public.profiles%rowtype;
  v_account public.profiles%rowtype;
  v_moved integer;
begin
  if p_guest_user_id is null
    or p_account_user_id is null
    or p_guest_user_id = p_account_user_id then
    raise exception 'guest and account user ids must be distinct and non-null'
      using errcode = '22023';
  end if;

  -- Lock both rows in a deterministic order so two concurrent merges that
  -- touch the same pair can never deadlock.
  perform 1
  from public.profiles p
  where p.user_id in (p_guest_user_id, p_account_user_id)
  order by p.user_id
  for update;

  select * into v_account
  from public.profiles p
  where p.user_id = p_account_user_id;

  if not found or v_account.account_type <> 'registered' then
    return jsonb_build_object('status', 'account_not_registered', 'moved_matches', 0);
  end if;

  select * into v_guest
  from public.profiles p
  where p.user_id = p_guest_user_id;

  if not found then
    return jsonb_build_object('status', 'nothing_to_merge', 'moved_matches', 0);
  end if;

  if v_guest.account_type <> 'guest' then
    return jsonb_build_object('status', 'guest_not_guest', 'moved_matches', 0);
  end if;

  if v_guest.merged_into_user_id = p_account_user_id then
    return jsonb_build_object('status', 'already_merged', 'moved_matches', 0);
  end if;

  if v_guest.merged_into_user_id is not null then
    return jsonb_build_object('status', 'merged_elsewhere', 'moved_matches', 0);
  end if;

  -- Rows where both UIDs already played are left alone: the account already
  -- sees them, and replacing the guest would duplicate the account UID.
  -- `summary.players` keeps its order; a missing/non-array value is untouched.
  update public.match_history h
  set
    participant_user_ids = array_replace(
      h.participant_user_ids, p_guest_user_id, p_account_user_id
    ),
    summary = case
      when jsonb_typeof(h.summary -> 'players') = 'array' then
        jsonb_set(
          h.summary,
          '{players}',
          (
            select coalesce(
              jsonb_agg(
                case
                  when jsonb_typeof(e.player) = 'object'
                    and e.player ->> 'user_id' = p_guest_user_id then
                    e.player || jsonb_build_object(
                      'user_id', p_account_user_id,
                      'display_name', v_account.display_name
                    )
                  else e.player
                end
                order by e.idx
              ),
              '[]'::jsonb
            )
            from jsonb_array_elements(h.summary -> 'players')
              with ordinality as e(player, idx)
          )
        )
      else h.summary
    end
  where h.participant_user_ids @> array[p_guest_user_id]
    and not (h.participant_user_ids @> array[p_account_user_id]);

  get diagnostics v_moved = row_count;

  update public.profiles
  set merged_into_user_id = p_account_user_id, merged_at = now()
  where user_id = p_guest_user_id;

  return jsonb_build_object('status', 'merged', 'moved_matches', v_moved);
end;
$$;

revoke all on function public.merge_guest_into_account(text, text)
  from public, anon, authenticated;

grant execute on function public.merge_guest_into_account(text, text)
  to service_role;
