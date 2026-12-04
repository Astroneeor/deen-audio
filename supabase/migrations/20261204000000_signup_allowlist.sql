-- Deen Audio: server hardening. Nothing here changes what the app sends or
-- reads, so server_info.schema_version stays as it is.
--
--  1. An optional allow-list for NEW accounts, for servers that should not
--     be open to anyone who finds the address (server/README.md, "Who may
--     sign up"). Off unless Auth is started with
--     GOTRUE_HOOK_BEFORE_USER_CREATED_ENABLED=true.
--  2. A row cap per account and table. The size checks in the first
--     migration are per row only; without a cap one verified account could
--     still fill the disk with unlimited rows.

-- ── 1. Sign-up allow-list ───────────────────────────────────────────────────

-- One row per address that may create an account, or `@example.org` for a
-- whole domain. Only the owner (Studio / psql) can read or change it.
create table public.signup_allowlist (
  entry text primary key
    check (entry = lower(btrim(entry)) and length(entry) between 3 and 320
           and position('@' in entry) > 0),
  note text check (length(note) <= 500),
  added_at timestamptz not null default now()
);
alter table public.signup_allowlist enable row level security;
revoke all on public.signup_allowlist from public, anon, authenticated;

-- GoTrue's "before user created" hook. Returns {} to let the sign-up go
-- ahead, or an error object to refuse it. It runs before any email is sent,
-- so a refused address costs no email. Accounts that already exist are not
-- affected: the hook is only asked about new ones.
create function public.hook_signup_allowlist(event jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  email text := lower(btrim(coalesce(event -> 'user' ->> 'email', '')));
begin
  if email <> '' and exists (
    select 1 from public.signup_allowlist a
    where a.entry = email
       or a.entry = '@' || split_part(email, '@', 2)
  ) then
    return '{}'::jsonb;
  end if;
  return jsonb_build_object('error', jsonb_build_object(
    'http_code', 403,
    'message', 'This server only accepts accounts its owner has added.'));
end;
$$;

revoke all on function public.hook_signup_allowlist(jsonb)
  from public, anon, authenticated;
grant execute on function public.hook_signup_allowlist(jsonb)
  to supabase_auth_admin;

-- ── 2. Row caps ─────────────────────────────────────────────────────────────

-- After each insert statement, counts the rows of every account that gained
-- one and refuses the statement when an account is over the table's cap.
-- Only rows that were really inserted are looked at: the app's upserts
-- mostly update, and those cost nothing here. The count uses the
-- (user_id, server_updated_at, id) pull index. Tombstones count too (they
-- are rows on disk). The caps are far above any real library.
create function public.sync_row_cap()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  cap bigint := tg_argv[0]::bigint;
  uid uuid;
  n bigint;
begin
  for uid in select distinct r.user_id from new_rows r loop
    execute format(
      'select count(*) from public.%I where user_id = $1', tg_table_name)
      into n using uid;
    if n > cap then
      raise exception 'Too many rows in % for one account (limit %).',
        tg_table_name, cap using errcode = '54000';
    end if;
  end loop;
  return null;
end;
$$;

revoke all on function public.sync_row_cap() from public, anon, authenticated;

do $$
declare
  caps constant jsonb := '{
    "bookmarks": 10000,
    "hadith_bookmarks": 50000,
    "settings": 5000,
    "playlists": 10000,
    "playlist_items": 200000,
    "track_states": 200000,
    "reading_sessions": 500000
  }';
  t text;
begin
  for t in select jsonb_object_keys(caps) loop
    execute format(
      'create trigger %I after insert on public.%I
         referencing new table as new_rows
         for each statement execute function public.sync_row_cap(%L)',
      t || '_row_cap', t, caps ->> t);
  end loop;
end;
$$;
