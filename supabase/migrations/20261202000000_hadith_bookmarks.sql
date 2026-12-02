-- Deen Audio: hadith bookmarks (app schema v3, `hadith_bookmarks` in
-- lib/core/database/tables/user_tables.dart), synced like the tables in
-- 20261201000000_sync_tables.sql: same sync columns, the shared
-- sync_before_write trigger (server time, clock clamp, owner kept, last
-- write wins), the pull index, forced RLS (own rows; no delete, tombstones
-- only), and rows removed with their account (on delete cascade).

create table public.hadith_bookmarks (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  -- `<collection>:<number>`, as the app's hadith tables key a hadith.
  hadith_key text not null check (length(hadith_key) between 1 and 200),
  unique (user_id, hadith_key)
);

-- Trigger, (user_id, server_updated_at, id) pull index, RLS and grants.
select public.sync_enable('public.hadith_bookmarks');

-- Lets "Test connection" tell a server that has this table from one that
-- does not.
update public.server_info set schema_version = 2;
