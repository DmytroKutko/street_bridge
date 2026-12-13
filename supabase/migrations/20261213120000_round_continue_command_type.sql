-- =============================================================================
-- Round-end Continue gate: `POST /game/:matchId/round/continue` commits each
-- confirmation through `public.commit_match_move` (row lock + `state_version`)
-- and logs it in `match_moves` with `command_type = 'round_continue'`.
-- =============================================================================

alter table public.match_moves
  drop constraint if exists match_moves_command_type_check;

alter table public.match_moves
  add constraint match_moves_command_type_check
    check (
      command_type in ('play_turn', 'draw_card', 'pass_turn', 'round_continue')
    );
