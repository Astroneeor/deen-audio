-- Deen Audio: accounts + sync, server side (self-hosted Supabase).
--
-- One table per sync-ready user-data table in the app's SQLite database
-- (lib/core/database/tables/user_tables.dart), with the same column names.
-- Design: docs/superpowers/specs/2026-12-01-accounts-and-sync-design.md
--
-- Every table carries the sync columns:
--   id                 uuid, generated on the device
--   user_id            owner (auth.users); rows are only ever visible to it
--   device_id          installation that last wrote the row
--   updated_at         client write time (UTC); last write wins on it
--   deleted_at         tombstone: rows are never hard-deleted by clients
--   server_updated_at  set by the server on every accepted write; the pull
--                      cursor, so device clocks never decide what is "new"

-- ── Shared trigger ──────────────────────────────────────────────────────────

-- Runs before every insert/update on a sync table:
--  * stamps server_updated_at with the server clock;
--  * clamps client times more than 5 minutes in the future to the server
--    time, so a device with a fast clock cannot win every conflict forever;
--  * keeps rows with their owner (user_id cannot change on update);
--  * last write wins: an update whose (updated_at, device_id) is not newer
--    than the stored row is discarded and the stored row is kept as is, so
--    an upsert of a stale row returns the winner instead of overwriting it.
create or replace function public.sync_before_write()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  server_now timestamptz := clock_timestamp();
begin
  new.server_updated_at := server_now;
  if new.updated_at > server_now + interval '5 minutes' then
    -- Milliseconds, the precision the app stores.
    new.updated_at := date_trunc('milliseconds', server_now);
  end if;
  if new.deleted_at is not null and new.deleted_at > new.updated_at then
    new.deleted_at := new.updated_at;
  end if;
  if tg_op = 'UPDATE' then
    new.user_id := old.user_id;
    if (new.updated_at, new.device_id) <= (old.updated_at, old.device_id) then
      return old;
    end if;
  end if;
  return new;
end;
$$;

-- Adds the sync trigger, the pull index, RLS and the grants to one table.
-- Clients may select, insert and update their own rows; there is no delete
-- policy (deletion is a tombstone), and anon gets nothing.
create or replace function public.sync_enable(tbl regclass)
returns void
language plpgsql
set search_path = ''
as $$
declare
  t text := (select relname from pg_class where oid = tbl);
begin
  execute format(
    'create trigger %I before insert or update on public.%I
       for each row execute function public.sync_before_write()',
    t || '_sync_before_write', t);
  execute format(
    'create index %I on public.%I (user_id, server_updated_at, id)',
    t || '_pull', t);
  execute format('alter table public.%I enable row level security', t);
  execute format('alter table public.%I force row level security', t);
  execute format(
    'create policy own_select on public.%I for select to authenticated
       using (user_id = (select auth.uid()))', t);
  execute format(
    'create policy own_insert on public.%I for insert to authenticated
       with check (user_id = (select auth.uid()))', t);
  execute format(
    'create policy own_update on public.%I for update to authenticated
       using (user_id = (select auth.uid()))
       with check (user_id = (select auth.uid()))', t);
  execute format('revoke all on public.%I from anon, authenticated', t);
  execute format(
    'grant select, insert, update on public.%I to authenticated', t);
end;
$$;

-- ── Tables ──────────────────────────────────────────────────────────────────
-- Size checks bound each row; the number of rows per account is capped in
-- 20261204000000_signup_allowlist.sql. Together they keep a misbehaving
-- client from filling the homelab disk.

create table public.bookmarks (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  surah_number int not null check (surah_number between 1 and 114),
  ayah_number int not null check (ayah_number between 1 and 286),
  unique (user_id, surah_number, ayah_number)
);

create table public.settings (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  key text not null check (length(key) between 1 and 200),
  value text not null check (length(value) <= 65536),
  unique (user_id, key)
);

create table public.playlists (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  name text not null check (length(name) <= 500),
  created_at timestamptz not null
);

-- No foreign key to playlists: items and their playlist may arrive in either
-- order, and both are tombstoned rather than deleted.
create table public.playlist_items (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  playlist_id uuid not null,
  position int not null,
  track_key text not null check (length(track_key) <= 2048)
);

create table public.track_states (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  track_key text not null check (length(track_key) <= 2048),
  is_favorite boolean not null default false,
  last_played timestamptz,
  unique (user_id, track_key)
);

create table public.reading_sessions (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  device_id uuid not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now(),
  started_at timestamptz not null,
  ended_at timestamptz,
  surah_number int not null check (surah_number between 1 and 114),
  from_ayah int not null check (from_ayah between 1 and 286),
  to_ayah int not null check (to_ayah between 1 and 286)
);

select public.sync_enable('public.bookmarks');
select public.sync_enable('public.settings');
select public.sync_enable('public.playlists');
select public.sync_enable('public.playlist_items');
select public.sync_enable('public.track_states');
select public.sync_enable('public.reading_sessions');

-- ── Account deletion ────────────────────────────────────────────────────────

-- Deletes the calling user's account. Every sync table references
-- auth.users with on delete cascade, so all of the user's rows go with it.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Internal helpers are not part of the API.
revoke all on function public.sync_enable(regclass) from public, anon, authenticated;
revoke all on function public.sync_before_write() from public, anon, authenticated;

-- ── Server info ─────────────────────────────────────────────────────────────

-- Lets the app's "Test connection" check that this server has the Deen Audio
-- schema, and which version, before anyone signs in.
create table public.server_info (
  id boolean primary key default true check (id),
  schema_version int not null
);
insert into public.server_info (schema_version) values (1);
alter table public.server_info enable row level security;
create policy read_all on public.server_info for select to anon, authenticated
  using (true);
revoke all on public.server_info from anon, authenticated;
grant select on public.server_info to anon, authenticated;
