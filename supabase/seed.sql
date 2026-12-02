-- Local development fixtures only. Never apply this to the production
-- server: it creates two throwaway accounts with known ids.
-- (The Supabase CLI applies seed.sql on `supabase db reset`; the Coolify
-- instructions in server/README.md apply migrations only.)
insert into auth.users (id, email, aud, role, created_at, updated_at)
values
  ('00000000-0000-4000-8000-00000000a11c', 'alice@example.test',
   'authenticated', 'authenticated', now(), now()),
  ('00000000-0000-4000-8000-000000000b0b', 'bob@example.test',
   'authenticated', 'authenticated', now(), now())
on conflict (id) do nothing;
