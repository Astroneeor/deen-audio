-- pgTAP tests for the sync tables: RLS, last-write-wins, clock clamping,
-- natural keys and account deletion. Runs inside one transaction and rolls
-- back. Run with supabase/tests/run_rls_tests.sh (Docker), or
-- `supabase test db` with the Supabase CLI.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(38);

-- Fixture users (same ids as seed.sql).
insert into auth.users (id, email, aud, role, created_at, updated_at) values
  ('00000000-0000-4000-8000-00000000a11c', 'alice@example.test',
   'authenticated', 'authenticated', now(), now()),
  ('00000000-0000-4000-8000-000000000b0b', 'bob@example.test',
   'authenticated', 'authenticated', now(), now())
on conflict (id) do nothing;

-- Sets both claim forms: GoTrue's auth.uid() reads request.jwt.claims, the
-- bare image's older one reads request.jwt.claim.sub.
create function pg_temp.as_user(uid text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claim.sub', uid, true),
         set_config('request.jwt.claims',
           json_build_object('sub', uid, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.as_admin() returns void language sql as $$
  select set_config('role', 'postgres', true),
         set_config('request.jwt.claim.sub', '', true),
         set_config('request.jwt.claims', '', true);
$$;

-- ── Own rows only ───────────────────────────────────────────────────────────
select pg_temp.as_user('00000000-0000-4000-8000-00000000a11c');

select lives_ok($$
  insert into bookmarks (id, user_id, device_id, updated_at, surah_number, ayah_number)
  values ('10000000-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-00000000a11c',
          'd0000000-0000-4000-8000-00000000000a',
          '2026-12-01T10:00:00Z', 2, 255)
$$, 'alice inserts her own bookmark');

select throws_ok($$
  insert into bookmarks (id, user_id, device_id, updated_at, surah_number, ayah_number)
  values ('10000000-0000-4000-8000-000000000002',
          '00000000-0000-4000-8000-000000000b0b',
          'd0000000-0000-4000-8000-00000000000a',
          '2026-12-01T10:00:00Z', 1, 1)
$$, '42501', null, 'alice cannot insert a row owned by bob');

select lives_ok($$
  insert into bookmarks (id, device_id, updated_at, surah_number, ayah_number)
  values ('10000000-0000-4000-8000-000000000003',
          'd0000000-0000-4000-8000-00000000000a',
          '2026-12-01T10:00:00Z', 1, 1)
$$, 'user_id defaults to the caller');

select throws_ok($$
  insert into bookmarks (id, user_id, device_id, updated_at, surah_number, ayah_number)
  values ('10000000-0000-4000-8000-000000000004',
          '00000000-0000-4000-8000-00000000a11c',
          'd0000000-0000-4000-8000-00000000000a',
          '2026-12-01T10:00:00Z', 2, 255)
$$, '23505', null, 'natural key is unique per user');

select throws_ok($$ delete from bookmarks $$, '42501', null,
  'clients cannot hard-delete (tombstones only)');

select pg_temp.as_user('00000000-0000-4000-8000-000000000b0b');

select is((select count(*) from bookmarks), 0::bigint, 'bob sees none of alice''s rows');

select lives_ok($$
  insert into bookmarks (id, user_id, device_id, updated_at, surah_number, ayah_number)
  values ('20000000-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000b0b',
          'd0000000-0000-4000-8000-00000000000b',
          '2026-12-01T10:00:00Z', 2, 255)
$$, 'bob may bookmark the same ayah as alice');

update bookmarks set deleted_at = now(), updated_at = '2026-12-01T11:00:00Z'
  where id = '10000000-0000-4000-8000-000000000001';
select pg_temp.as_admin();
select is((select deleted_at from bookmarks where id = '10000000-0000-4000-8000-000000000001'),
  null, 'bob cannot update alice''s row');

-- ── Last write wins ─────────────────────────────────────────────────────────
select pg_temp.as_user('00000000-0000-4000-8000-00000000a11c');

insert into settings (id, user_id, device_id, updated_at, key, value)
values ('30000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-00000000a11c',
        'd0000000-0000-4000-8000-00000000000a',
        '2026-12-01T10:00:00Z', 'quran.fontSize', '28');
select pg_temp.as_admin();
create temp table first_stamp as
  select server_updated_at from settings where key = 'quran.fontSize';
grant select on first_stamp to authenticated;
select pg_temp.as_user('00000000-0000-4000-8000-00000000a11c');

-- Stale write (older updated_at) via upsert: the stored row is kept.
insert into settings (id, user_id, device_id, updated_at, key, value)
values ('30000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-00000000a11c',
        'd0000000-0000-4000-8000-00000000000b',
        '2026-12-01T09:00:00Z', 'quran.fontSize', '20')
on conflict (id) do update set device_id = excluded.device_id,
  updated_at = excluded.updated_at, value = excluded.value;
select is((select value from settings where key = 'quran.fontSize'), '28',
  'an older write does not overwrite a newer one');
select is((select server_updated_at from settings where key = 'quran.fontSize'),
  (select server_updated_at from first_stamp),
  'a discarded write leaves server_updated_at alone');

-- Same time, lower device id: loses the tie-break.
update settings set value = '21', device_id = 'd0000000-0000-4000-8000-000000000001'
  where key = 'quran.fontSize';
select is((select value from settings where key = 'quran.fontSize'), '28',
  'equal updated_at: the lower device_id loses');

-- Same time, higher device id: wins the tie-break.
update settings set value = '30', device_id = 'd0000000-0000-4000-8000-0000000000ff'
  where key = 'quran.fontSize';
select is((select value from settings where key = 'quran.fontSize'), '30',
  'equal updated_at: the higher device_id wins');

-- Newer write wins.
update settings set value = '32', updated_at = '2026-12-01T12:00:00Z',
  device_id = 'd0000000-0000-4000-8000-00000000000a'
  where key = 'quran.fontSize';
select is((select value from settings where key = 'quran.fontSize'), '32',
  'a newer write wins');

-- Tombstone travels like any other write.
update settings set deleted_at = '2026-12-01T13:00:00Z', updated_at = '2026-12-01T13:00:00Z'
  where key = 'quran.fontSize';
select isnt((select deleted_at from settings where key = 'quran.fontSize'), null,
  'a soft delete is stored as a tombstone');

-- ── Server time ─────────────────────────────────────────────────────────────
insert into playlists (id, user_id, device_id, updated_at, name, created_at)
values ('40000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-00000000a11c',
        'd0000000-0000-4000-8000-00000000000a',
        now() + interval '3 days', 'Fast clock', now());
select ok((select updated_at <= clock_timestamp() from playlists
           where id = '40000000-0000-4000-8000-000000000001'),
  'client times far in the future are clamped to server time');
select ok((select server_updated_at > (select server_updated_at from first_stamp)
                  and server_updated_at <= clock_timestamp()
           from playlists where id = '40000000-0000-4000-8000-000000000001'),
  'server_updated_at is the server clock at the write');

update playlists set user_id = '00000000-0000-4000-8000-000000000b0b'
  where id = '40000000-0000-4000-8000-000000000001';
select is((select count(*) from playlists), 1::bigint,
  'a row cannot be handed to another user');

-- ── Hadith bookmarks ────────────────────────────────────────────────────────
select pg_temp.as_user('00000000-0000-4000-8000-00000000a11c');

select lives_ok($$
  insert into hadith_bookmarks (id, device_id, updated_at, hadith_key)
  values ('50000000-0000-4000-8000-000000000001',
          'd0000000-0000-4000-8000-00000000000a',
          '2026-12-01T10:00:00Z', 'hadeethenc-en:3')
$$, 'alice bookmarks a hadith');

select throws_ok($$
  insert into hadith_bookmarks (id, device_id, updated_at, hadith_key)
  values ('50000000-0000-4000-8000-000000000002',
          'd0000000-0000-4000-8000-00000000000a',
          '2026-12-01T10:00:00Z', 'hadeethenc-en:3')
$$, '23505', null, 'hadith_key is unique per user');

-- Stale tombstone (older updated_at): the live bookmark is kept.
update hadith_bookmarks set deleted_at = '2026-12-01T09:00:00Z',
  updated_at = '2026-12-01T09:00:00Z'
  where id = '50000000-0000-4000-8000-000000000001';
select is((select deleted_at from hadith_bookmarks
           where id = '50000000-0000-4000-8000-000000000001'),
  null, 'an older hadith bookmark write does not win');

select throws_ok($$ delete from hadith_bookmarks $$, '42501', null,
  'hadith bookmarks cannot be hard-deleted');

select pg_temp.as_user('00000000-0000-4000-8000-000000000b0b');
select is((select count(*) from hadith_bookmarks), 0::bigint,
  'bob sees none of alice''s hadith bookmarks');
select lives_ok($$
  insert into hadith_bookmarks (id, device_id, updated_at, hadith_key)
  values ('60000000-0000-4000-8000-000000000001',
          'd0000000-0000-4000-8000-00000000000b',
          '2026-12-01T10:00:00Z', 'hadeethenc-en:3')
$$, 'bob may bookmark the same hadith as alice');

-- ── Anonymous access ────────────────────────────────────────────────────────
select set_config('role', 'anon', true);
select throws_ok($$ select * from bookmarks $$, '42501', null,
  'anon cannot read sync tables');
select is((select schema_version from server_info), 2,
  'anon can read server_info');
select throws_ok($$ select * from hadith_bookmarks $$, '42501', null,
  'anon cannot read hadith bookmarks');
select throws_ok($$ select public.delete_my_account() $$, '42501', null,
  'anon cannot call delete_my_account');

-- ── Sign-up allow-list and row caps ─────────────────────────────────────────
select throws_ok($$ select * from signup_allowlist $$, '42501', null,
  'anon cannot read the sign-up allow-list');
select throws_ok(
  $$ select public.hook_signup_allowlist('{"user":{"email":"a@b.test"}}') $$,
  '42501', null, 'anon cannot call the sign-up hook');

select pg_temp.as_admin();
insert into signup_allowlist (entry) values
  ('carol@example.test'), ('@family.test');
select is(
  public.hook_signup_allowlist('{"user":{"email":"Carol@Example.test"}}'),
  '{}'::jsonb, 'a listed address may sign up, whatever its letter case');
select is(
  public.hook_signup_allowlist('{"user":{"email":"anyone@family.test"}}'),
  '{}'::jsonb, 'a listed domain may sign up');
select is(
  public.hook_signup_allowlist('{"user":{"email":"eve@example.test"}}')
    #>> '{error,http_code}', '403', 'an unlisted address is refused');
select is(
  public.hook_signup_allowlist('{"user":{}}') #>> '{error,http_code}',
  '403', 'a sign-up without an email is refused');

-- A small cap for the test; the real ones are in the migration.
drop trigger playlists_row_cap on playlists;
create trigger playlists_row_cap after insert on playlists
  referencing new table as new_rows
  for each statement execute function public.sync_row_cap('2');
select pg_temp.as_user('00000000-0000-4000-8000-000000000b0b');
insert into playlists (id, device_id, updated_at, name, created_at) values
  ('30000000-0000-4000-8000-0000000000c1',
   'd0000000-0000-4000-8000-00000000000b', '2026-12-01T10:00:00Z', 'one', now()),
  ('30000000-0000-4000-8000-0000000000c2',
   'd0000000-0000-4000-8000-00000000000b', '2026-12-01T10:00:00Z', 'two', now());
select throws_ok($$
  insert into playlists (id, device_id, updated_at, name, created_at) values
    ('30000000-0000-4000-8000-0000000000c3',
     'd0000000-0000-4000-8000-00000000000b', '2026-12-01T10:00:00Z', 'three', now())
$$, '54000', null, 'an account cannot go over a table''s row cap');
select lives_ok($$
  insert into playlists (id, device_id, updated_at, name, created_at) values
    ('30000000-0000-4000-8000-0000000000c1',
     'd0000000-0000-4000-8000-00000000000b', '2026-12-02T10:00:00Z', 'renamed', now())
  on conflict (id) do update set name = excluded.name,
    updated_at = excluded.updated_at
$$, 'an upsert of an existing row still works at the cap');

-- ── Account deletion ────────────────────────────────────────────────────────
select pg_temp.as_user('00000000-0000-4000-8000-00000000a11c');
select lives_ok($$ select public.delete_my_account() $$,
  'alice deletes her account');
select pg_temp.as_admin();
select is((select count(*) from bookmarks
           where user_id = '00000000-0000-4000-8000-00000000a11c')
        + (select count(*) from settings
           where user_id = '00000000-0000-4000-8000-00000000a11c')
        + (select count(*) from playlists
           where user_id = '00000000-0000-4000-8000-00000000a11c')
        + (select count(*) from hadith_bookmarks
           where user_id = '00000000-0000-4000-8000-00000000a11c')
        + (select count(*) from auth.users
           where id = '00000000-0000-4000-8000-00000000a11c'),
  0::bigint, 'account deletion removes all of alice''s rows');
select is((select count(*) from hadith_bookmarks), 1::bigint,
  'bob''s hadith bookmark survives alice''s account deletion');

select * from finish();
rollback;
