# Accounts and sync (self-hosted Supabase)

Status: built (round 2, SYNC). Owner approved `supabase_flutter` and a
self-hosted Supabase on the homelab (Coolify), not Firebase.

Builds on `docs/sync-readiness.md` and the "Sync-ready records" section of
`2026-11-13-data-foundation-and-downloads-design.md`. The app's SQLite schema
is **unchanged** (still v2): every synced table already has the sync columns,
and all sync bookkeeping lives in `device_settings`.

## Goals and non-goals

- Signing in is optional. Without a server or an account the app works
  exactly as before, fully offline. No screen asks for an account.
- With an account: bookmarks, synced settings, playlists, playlist items,
  favourites/last-played (`track_states`) and reading history follow the user
  between devices. Adding a table later is one line.
- The server is the owner's: one Supabase on the homelab. No third-party
  cloud, no analytics, no content upload (Quran text, audio and file paths of
  downloads never leave the device).
- Not now: live (realtime) sync, sharing between users, web/phone apps.

## Architecture

```
SettingsScreen ─ AccountTile ─ AccountController (features/account)
                                  │  owns, per configured server:
                                  ├─ AccountGateway  ── SupabaseAccountGateway (GoTrue)
                                  ├─ SupabaseSyncService ── SyncRemote ── SupabaseSyncRemote (PostgREST)
                                  │        └─ SyncSteps (pull/push per table) ── LocalSyncStore (Drift)
                                  └─ SyncScheduler (start / interval / resume / debounced push / backoff)
AccountSyncScope (app.dart builder) starts the controller at launch and
forwards "app resumed".
AccountAuthSession (main.dart) holds deviceId + the signed-in userId; the
SyncStamper reads it, so new rows are stamped with the account.
```

Only `SupabaseAccountGateway`, `SupabaseSyncRemote` and `supabase_errors.dart`
(under `lib/core/sync/supabase/`) import Supabase. Everything else is tested
against fakes with the same rules as the SQL (`test/support/fake_*`).

`SupabaseClient` is constructed directly (no `Supabase.initialize` singleton,
in line with "no static singletons"); the session is persisted by the gateway
in `device_settings` (`sync.session`), so no `shared_preferences` is needed.

That is plain text in the SQLite file. On Linux and macOS the gateway makes
the file owner-only (0600, folder 0700) before a session is written or
restored; that keeps other accounts on the computer out and nothing more.
A program running as the user, or a copy of the file, still gets a working
refresh token, bounded only by the server's token rotation and by signing
out. The OS credential store would be the right place and needs a package
the owner has not approved yet. Full account: `docs/sync-readiness.md`,
"Where the session is kept, and what that risks".

## Authentication: one-time code by email

Sign-in is **email + a one-time numeric code** (GoTrue email OTP,
`signInWithOtp` then `verifyOTP(type: email)`), with the implicit flow. The
server decides the code's length and lifetime: 8 digits and 10 minutes in
`server/` (the app's field takes up to 10 digits and names no length).
Guessing is held off on the server by a total limit on code attempts at the
gateway and per-client limits in GoTrue, and sign-up can be closed or restricted to an allow-list;
there is no captcha, because the desktop app has nowhere to show one
(`server/README.md`, "Sign-in security").

**Server address.** The app connects only to `https://`, to `http://` on
this computer (localhost, 127.x, ::1), or to `http://` on a private-network
address that the user confirmed in the server dialog as being on their own
network (`sync.server.lanConfirmed` holds that exact address). The rule is
applied when saving and again on every start, so a saved or built-in
address that fails it is not contacted and the tile says why
(`lib/features/account/data/server_url_policy.dart`).

Why:

- **No redirect.** Magic links and OAuth need a deep link or a loopback HTTP
  server to bring the browser back to a desktop app; Linux in particular has
  no reliable URL-scheme registration for a Flutter bundle. A code is typed
  into the app, so nothing has to come back.
- **No password** to store, reset or leak; the account is created on first
  sign-in. Email + password would also work without a redirect, but needs a
  reset flow (which itself is a code or link email), so SMTP is required
  either way and the code alone is simpler.
- Works the same on desktop, phone and web later.

The email templates (`server/email-templates/`) show `{{ .Token }}`; the
default Supabase templates only show a link. The prompt in the dialog tells
the user what will be added to the account and that the prayer location
stays on the device.

## Server schema (supabase/migrations)

One Postgres table per user-data table, same names and columns
(`20261201000000_sync_tables.sql`):

| table | own columns | natural key (unique per user) |
|---|---|---|
| bookmarks | surah_number, ayah_number | (user_id, surah_number, ayah_number) |
| settings | key, value (JSON text) | (user_id, key) |
| playlists | name, created_at | — |
| playlist_items | playlist_id, position, track_key | — (no FK: items and playlist may arrive in either order) |
| track_states | track_key, is_favorite, last_played | (user_id, track_key) |
| reading_sessions | started_at, ended_at, surah_number, from_ayah, to_ayah | — |

Common columns: `id uuid pk`, `user_id uuid not null default auth.uid()
references auth.users on delete cascade`, `device_id uuid`, `updated_at`,
`deleted_at`, plus **`server_updated_at`** (server-assigned, the pull cursor).
Size checks on text columns protect the homelab disk. Index
`(user_id, server_updated_at, id)` per table for pulls.

**RLS** on every table (forced): `select`/`insert`/`update` for
`authenticated` where `user_id = auth.uid()`; **no delete policy and no
delete grant** (deletion is a tombstone); `anon` has no access.
`server_info(schema_version)` is readable by anyone (the app's "Check and
save" uses it).

**Trigger `sync_before_write`** (before insert/update, every table):

1. `server_updated_at := clock_timestamp()`.
2. Client `updated_at` more than 5 minutes in the future is clamped to server
   time (ms precision), and `deleted_at` is kept ≤ `updated_at`.
3. `user_id` cannot change on update.
4. **Last write wins:** if `(new.updated_at, new.device_id) <=
   (old.updated_at, old.device_id)` the update is discarded (`return old`).
   An upsert of a stale row therefore returns the stored winner.

**`delete_my_account()`** (security definer, `authenticated` only) deletes
the caller from `auth.users`; every row cascades.

Tests: `supabase/tests/rls_test.sql` (pgTAP, 22 checks: own rows only, no
cross-user insert/update/read, no hard delete, natural keys per user, LWW +
tie-break, discarded writes keep `server_updated_at`, tombstones, clamping,
no owner change, anon denied, account deletion cascades). Run with
`supabase/tests/run_rls_tests.sh` (throwaway `supabase/postgres` container).

## Sync algorithm

Per table, in registry order (parents first). Cursors live in
`device_settings`:

| key | meaning |
|---|---|
| `sync.pull.<table>` | newest `server_updated_at` pulled |
| `sync.push.<table>` | `<updated_at ms>:<id>` of the last row pushed |
| `sync.account.userId` | account the cursors belong to |
| `sync.lastSyncedAt` | last fully successful sync |
| `sync.session` | GoTrue session (tokens) |
| `sync.server.url`, `sync.server.anonKey` | server, overriding the `--dart-define` defaults |
| `sync.server.lanConfirmed` | the http:// private-network address the user confirmed as their own network |
| `sync.account.email` | shown in the tile |

**sync()** = first push for tables never pushed under this account → pull
all → push all → record `lastSyncedAt`. Calls while a sync runs join it.

**Pull.** `GET … where server_updated_at > cursor − 1 min order by
(server_updated_at, id) limit 500`, then keyset pages
(`server_updated_at > t or (= t and id > last)`). The one-minute overlap
covers a transaction that started earlier but committed later (its
`server_updated_at` is older than rows already seen); re-applied rows are
no-ops. Each page is applied in one SQLite transaction, then the cursor
moves. Applying a row:

- find the local row by id, else by a natural key;
- none: insert;
- remote newer (`updated_at`, then `device_id`; same rule as the trigger):
  replace (dropping a local duplicate that had another id);
- local newer: keep; if it matched by natural key under another id, re-key
  it to the server's id and push it again.

So the same bookmark made offline on two devices converges on one row.

**Push.** Rows with `(updated_at, id)` after the push mark **and**
`device_id = this device` (rows pulled from other devices are already on the
server, so they are never echoed). The first push for an account has no mark
and sends **every** row (that is the claim, see below). Batches of 200 are
upserted (`on conflict (id)`) with `user_id` set to the account; the server's
copy of each row (winner or clamped) replaces the local row unless the row
was edited again meanwhile. A natural-key clash (`23505`) → pull that table
(merges) → push again. Settings listed in `localOnlySettingKeys`
(`prayer.location`) are never pushed and ignored if pulled.

**Clock skew.** Device clocks never decide what is "new" on the server: the
pull cursor is server time. Conflict order uses client `updated_at` (that is
the user's intent), with the server clamping times in the future so a fast
clock cannot win forever. Locally, if the clock is now behind the push mark
(it went back), the mark is dropped and everything is pushed again; the
server ignores what it already has.

**Tombstones.** Deletes are `deleted_at` + `updated_at` writes (the
repositories already soft-delete) and travel like any edit. They are kept
indefinitely for now; a later cleanup can purge tombstones older than, say,
a year on the server and locally.

## Background sync

`SyncScheduler`, while signed in: sync at start (after restoring the saved
session, which needs no network), every 10 minutes, on app resume (unless a
sync ran in the last 2 minutes), and a **push** 5 s after the last write to a
synced table (Drift `tableUpdates`; pushes do no network call when nothing is
pending). Before each sync the access token is refreshed if expired.

## Rows created before sign-in (claiming)

On sign-in (and on restoring a session) `attachAccount(userId)`:

- if the cursors belong to another account (or none), reset all cursors;
- set `user_id` on every local row not owned by this account (no
  `updated_at` change: not an edit);
- the next sync's first push sends all local rows.

The sign-in dialog says so: "Bookmarks, playlists, favourites, reading
history and settings on this device are added to the account. Your prayer
location stays on this device."

Signing into a *different* account later adds the device's data to that
account too (the device holds one library). Owners who want separate
libraries per person should use separate OS accounts.

## Sign-out

Local only (`signOut(scope: local)`, works offline): the scheduler stops, the
session is removed from `device_settings`, `AuthSession.userId` becomes null.
**All local data stays** and the app keeps working; new rows have
`user_id = null` and are claimed at the next sign-in. Cursors are kept, so
signing back into the same account resumes incrementally.

## Account deletion

Settings → Account → ⋯ → "Delete account…" (confirmation names what is
deleted). `rpc('delete_my_account')` deletes the user and, by cascade, every
synced row on the server. Locally: data is kept, detached (`user_id = null`),
cursors and the account id forgotten, signed out, with a notice. Other
devices of that account find their session refused at their next sync and
sign out with "Your session ended…" (their local data also stays).

## Privacy and data minimisation

Stored on the server per user:

- the auth record (email, sign-in timestamps; GoTrue also keeps an audit log
  with IP addresses, which the owner can prune);
- the six synced tables, nothing else. Values: ayah numbers, setting keys and
  JSON values, playlist names, track keys (`dl:<catalog file id>` or
  `lib:<path relative to the library folder>`, which can reveal file names),
  favourite flags, last-played and reading times.

Not stored: device names, file paths outside the library-relative key,
downloads, library contents, audio, Quran text, location (prayer location is
local-only), analytics. The device id is a random UUID. The anon key in the
app is public by design; RLS is what protects data. Studio is optional and
behind basic auth; keep it off the public internet.

## Failure modes and retries

| failure | behaviour |
|---|---|
| offline / DNS / timeout / 5xx | status "Server unreachable · will retry"; scheduler backoff 30 s, 1, 2, 4 … 15 min; cursors only move after a successful page or batch, so nothing is lost or duplicated |
| session refused (expired refresh token, account deleted) | sync stops, signed out with a notice; local data kept |
| natural-key clash on push | pull + merge + push again (once per sync) |
| stale push (another device wrote later) | server keeps the winner and returns it; local takes it |
| app killed mid-sync | each page/batch is atomic locally; cursors resume |
| server lacks the schema | "Check and save" refuses the server with a message to apply the migrations |
| wrong code / expired code / rate limit | message in the sign-in dialog |
| clock far ahead | server clamps; clock went back | full re-push |

## Adding a synced table

1. Drift table with `SyncColumns`, written through `SyncStamper`, soft
   deletes, unique natural key if it has one.
2. Same table on the server: copy a `create table` block in a new migration
   and `select public.sync_enable('public.<table>');`.
3. One line in `lib/core/sync/sync_registry.dart`: `db.<table>.synced(),`.

Hadith bookmarks (CONTENT agent) will need exactly these three steps once
their table lands in schema v3.

## Website and phone apps (later)

- **Phone (Android/iOS):** the same Flutter code; sync, auth and the tile work
  unchanged (email code needs no deep links). Needs platform folders, the
  `--dart-define` server defaults, background-fetch limits respected (sync on
  resume already covers most of it), and secure storage for the session
  could replace `device_settings` on mobile.
- **Website:** either Flutter web (Drift has a web backend via sqlite3 WASM;
  `just_audio` works on web; downloads/library scanning do not apply) or a
  separate site using `supabase-js` against the same tables and RLS. Either
  way the server needs CORS (Kong's cors plugin is already on) and the
  email templates/`SITE_URL` pointing at the site. A read-only web view of
  bookmarks/reading history is the simplest first step.
- **Realtime:** optional profile in the compose file; adding a Postgres
  changes subscription later only shortens the delay, the algorithm stays.
