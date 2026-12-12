-- Local development seed data ONLY (`dev` flavor).
-- Executed automatically on `./scripts/supabase-dev-reset.sh` and never auto-run on `prod`.

insert into public.profiles (user_id, guest_code, display_name)
values
  ('dev-seed-user-1001', '1001', 'Guest_1001'),
  ('dev-seed-user-1002', '1002', 'Guest_1002'),
  ('dev-seed-user-1003', '1003', 'Guest_1003')
on conflict (user_id) do nothing;
