# Sync readiness

> **Update 2026-12-01:** optional accounts and sync are now built against a
> self-hosted Supabase: see
> `docs/superpowers/specs/2026-12-01-accounts-and-sync-design.md`,
> `supabase/` (server schema, RLS) and `server/` (how to run it). The
> layout below is unchanged; the "Intended server mapping" became real with
> one addition, a server-assigned `server_updated_at` used as the pull
> cursor. `LocalAuthSession` is now only used by tests; the app runs with
> `AccountAuthSession`, and `NoopSyncService` remains for code outside the
> account feature.

This note records how the local SQLite database is laid out so that adding
sync was an addition, not a migration.

Design source: `docs/superpowers/specs/2026-11-13-data-foundation-and-downloads-design.md`,
section "Sync-ready records".

## What exists today

Every **user-data** table (`lib/core/database/tables/user_tables.dart`)
carries the same five columns (`lib/core/database/sync_columns.dart`):

| Column | Meaning |
|---|---|
| `id` | UUID text primary key, generated on the device |
| `updated_at` | UTC time of the last write (stored as UTC milliseconds) |
| `deleted_at` | null, or the UTC time the row was deleted. Rows are hidden, not removed, so a deletion can travel to other devices |
| `device_id` | UUID of the installation that last wrote the row |
| `user_id` | null while the app runs as the local user; set once an account is attached |

User-data tables: `bookmarks`, `settings`, `playlists`, `playlist_items`,
`track_states`, `reading_sessions`, `hadith_bookmarks` (v3; natural key
`hadith_key`, e.g. `hadeethenc-en:1751`, so it survives re-imports).

Tables with a natural key declare it unique (`bookmarks (surah_number,
ayah_number)`, `settings (key)`, `track_states (track_key)`), so re-adding
something that was soft-deleted revives the same row and id instead of
creating a second one. `playlist_items (playlist_id, position)` is indexed for
ordering only and is deliberately not unique: soft-deleted rows keep their old
position and reordering passes through transient duplicates.

Not synced, ever:

- Content tables (`surahs`, `ayahs`): seeded from the bundled Quran JSON on
  each device and identical everywhere. Quran text is never edited or
  uploaded.
- Downloaded content tables (v3: `content_packs`, `hadith_collections`,
  `hadith_categories`, `hadiths`, `hadith_category_links`, `hadith_search`,
  `quran_translations`, `tafsir_entries`, `word_translations`,
  `quran_words`): imported on each device from the source the user chose
  to download, replaced as a whole on update. Quran Foundation content must
  not be redistributed, so it can never be uploaded.
- Device tables (`tracks`, `download_items`, `device_settings`): file paths,
  download progress, the device id and other per-installation facts.

Supporting code:

- `SyncStamper` (`lib/core/sync/sync_stamper.dart`) is the one place writes
  get a new id, the UTC write time, `device_id` and `user_id`, so no
  repository forgets to stamp a row.
- `AuthSession` (`lib/core/sync/auth_session.dart`): today
  `LocalAuthSession`, a permanent local user (`userId == null`) whose device
  id lives in `device_settings`.
- `SyncService` (`lib/core/sync/sync_service.dart`): `push()`, `pull()`,
  `status`. Today `NoopSyncService`. Repositories never call it.

## Intended server mapping (future, Supabase / Postgres)

- **One Postgres table per user-data table**, with the same columns and the
  same names (`id uuid primary key`, `updated_at timestamptz`,
  `deleted_at timestamptz null`, `device_id uuid`, `user_id uuid`), plus the
  table's own columns and the same unique natural keys scoped by user
  (for example `unique (user_id, surah_number, ayah_number)` on `bookmarks`).
- **Row-level security** on every table: a user can select, insert and update
  only rows where `user_id = auth.uid()`. Rows are never hard-deleted by
  clients; deletion is `deleted_at = now()`.
- **Conflict rule: last write wins on `updated_at`.** When the same row (same
  `id`, or the same natural key) changed on two devices, the later
  `updated_at` is kept. All times are UTC, so comparison is a plain ordering.
- **Change tracking:** a coordinator (not the repositories) pushes local rows
  with `updated_at` after the last successful sync and pulls remote rows
  changed since then. Soft-deleted rows are pushed like any other change.
- **Attaching an account:** when a user signs in for the first time, local
  rows with `user_id IS NULL` are stamped with the new user id and pushed.
  `AuthSession` gains a signed-in implementation; nothing else changes.

Whether sync is hand-written against Supabase or done by a sync engine (for
example PowerSync, which pairs SQLite with Postgres) is left open; both work
with this layout.

## Two accounts on one device

The local database is one per installation, not one per account. When a
second account signs in on a device that another account used (same server
or not), these rules apply (`SupabaseSyncService.attachAccount`,
`SyncSteps.push`, tested in `test/sync_account_switch_test.dart`):

- **Rows of another account are left alone.** They stay on the device with
  their `user_id` and their ids, remain visible in the app (the app shows
  everything in the local database), and are never uploaded to the account
  that is signed in now. A push only reads rows whose `user_id` is the
  signed-in account.
- **Rows that belong to nobody** (`user_id` null: made while signed out) are
  claimed by the account that signs in next, and pushed.
- **Cursors are per account.** A different account than last time starts with
  empty pull and push cursors.
- **The user is told once**, after the sign-in that changed the account: the
  Account tile says that this device also holds data saved under another
  account, which stays here and is not uploaded.
- **Editing another account's row makes it yours.** Repositories update rows
  in place, so an edit under account B of a row that was A's stamps it with
  B but keeps A's row id, which the server refuses for B (row-level
  security, Postgres 42501, `SyncForbiddenException`). The push then gives
  that row a new id, points the rows that reference it at the new id
  (`syncReferences`: playlist items follow their playlist) and sends it as
  B's own row. A's row on the server is not touched. Items of a playlist
  that still belong to A follow the new id on this device only. The row is
  sent under the new id first and takes it locally only once the server
  accepted it; the new id is remembered per account (`sync.rekey.*` in
  `device_settings`), so a lost answer or a later try sends the same one.
- **A refusal a new id does not cure** (42501 is also "permission denied
  for table": a missing grant or half-applied migration) changes nothing on
  this device. The status becomes `SyncStatus.refused`, the scheduler stops
  trying on its own (the same answer would come back) and the Account tile
  says the server refused the changes; "Sync now" tries once more.
- **Same bookmark, setting or favourite in both accounts.** Natural keys are
  unique locally, so only one copy fits. When B's server already has the
  item, B's copy replaces A's local copy on pull (A's copy stays in A's
  account on the server).
- **Signing back in to A** finds A's untouched rows with their original ids,
  so nothing is duplicated; A's cursors start over and A's rows are compared
  with the server again.
- **Deleting an account** detaches only that account's rows (they become
  rows that belong to nobody); other accounts' rows keep their owner.

Known limits: edits made to A's rows while signed out become the next
account's rows by the rules above; and a change A made here that was never
pushed (offline) is only uploaded when A signs in on this device again.

## Where the session is kept, and what that risks

When someone signs in, the GoTrue session (a one-hour access token and a
long-lived refresh token) and the account email are stored as plain text in
`device_settings` (`sync.session`, `sync.account.email`), that is, in
`deen_audio.sqlite` in the app-support folder. The same file holds the
reading history and the prayer location. Nothing is stored until a server
is set up and someone signs in; signing out removes the session row.

What protects it:

- **Other accounts on the same computer.** On Linux and macOS the app sets
  the database file and its `-wal`/`-shm`/`-journal` side files to 0600 and
  the folder to 0700 (`restrictAppDatabaseFiles()` in
  `lib/core/database/connection/private_files.dart`; SQLite creates later
  side files with the main file's mode). Today this runs before a session
  is written or restored, so it covers every install that has a session;
  the connection factory can also call it at open. On Windows the file is
  inside the user's profile (`%APPDATA%`), which other accounts cannot read
  by default; the app changes nothing there.
- **A stolen token ages out.** The server rotates refresh tokens
  (`GOTRUE_SECURITY_REFRESH_TOKEN_ROTATION_ENABLED`, reuse interval 10 s):
  once the real device has refreshed, an older copy is useless, and
  presenting it ends that session.
- **The transport.** The app refuses a server address that is not https,
  except this computer and a private-network address the user confirmed.

What does NOT protect it (the honest part):

- **Programs running as the same user** can read the file. File modes do
  nothing against that.
- **A copy of the file** (a backup, a home folder synced to a cloud drive,
  a zip sent for support) carries a working refresh token until the real
  device next refreshes or the user signs out. Whoever has it can read that
  account's synced data and delete the account. Never ask users for the
  database file; if one must be shared, sign out first.
- **The file is not encrypted**, on any platform. A stolen unencrypted
  disk gives the session and all local data.
- **Web (installable PWA).** The database is in the browser's origin
  storage. Any script running on the app's origin could read the session,
  as with every browser app that keeps a refresh token; the app loads no
  third-party scripts, and that has to stay true.

The better home for the refresh token is the operating system's credential
store (libsecret / Keychain / Windows Credential Manager). That needs a
package outside the approved list (for example `flutter_secure_storage`,
which also adds a libsecret runtime dependency on Linux), so it waits for
the owner's decision. Only `SupabaseAccountGateway` reads and writes the
session, so the change would be confined to that class.

## Rules for new tables

1. User data that should follow the user between devices: add `SyncColumns`,
   write through `SyncStamper`, soft-delete instead of deleting, and give it a
   unique natural key if it has one.
2. Anything device-specific (paths, caches, progress): a plain table in
   `device_tables.dart`, never synced.
3. Store every timestamp with `UtcDateTimeConverter`.
4. To sync it: add the same table to a new file in `supabase/migrations/`
   (copy a `create table` block, then `select public.sync_enable(...)`) and
   add one line, `db.<table>.synced(),`, to
   `lib/core/sync/sync_registry.dart`.
