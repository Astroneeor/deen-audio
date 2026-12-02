# Deen Audio sync server

Optional. The app works fully offline without it. With it, people can sign
in with a code sent by email and keep bookmarks, playlists, favourites,
reading history and settings in step across their devices.

The server is a self-hosted [Supabase](https://supabase.com/docs/guides/self-hosting):
Postgres + Auth (GoTrue) + PostgREST behind a gateway. The app needs only
those three; Storage, Edge Functions, Realtime, analytics and the pooler are
unused. Design: `docs/superpowers/specs/2026-12-01-accounts-and-sync-design.md`.

Two ways to run it:

- **A. Coolify's built-in Supabase service** (recommended on the homelab).
- **B. `server/docker-compose.yml`**: a lean stack (db, auth, rest, kong;
  Studio and Realtime as profiles) for plain Docker or Dockge.

Either way you then: apply the migration, set up SMTP and the code email,
give the app the URL and anon key, and set up backups.

Nothing here is deployed automatically, and no secret is in the repo.

---

## A. Coolify (built-in Supabase template)

1. **Create the service.** Coolify → Project → *+ New* → *Service* →
   search **Supabase** → choose the server → *Continue*. Do not deploy yet.
2. **Domain.** On the `supabase-kong` service set the domain, e.g.
   `https://sync.example.org:8000` (Coolify's Traefik terminates TLS and
   forwards to Kong's port 8000). This fills `SERVICE_URL_SUPABASEKONG`.
3. **Environment variables** (service → *Environment Variables*). Coolify
   generates `SERVICE_PASSWORD_*`, `SERVICE_SUPABASEANON_KEY` and
   `SERVICE_SUPABASESERVICE_KEY`; leave those. Set:

   | variable | value |
   |---|---|
   | `API_EXTERNAL_URL` | `https://sync.example.org` (the public URL; the template default `http://supabase-kong:8000` breaks email links and the JWT issuer) |
   | `GOTRUE_SITE_URL` | `https://sync.example.org` |
   | `ENABLE_EMAIL_SIGNUP` | `true` |
   | `ENABLE_EMAIL_AUTOCONFIRM` | `false` |
   | `ENABLE_PHONE_SIGNUP` | `false` |
   | `ENABLE_ANONYMOUS_USERS` | `false` |
   | `DISABLE_SIGNUP` | `false` (`true` = only existing accounts, e.g. a family server; create accounts in Studio → Authentication) |
   | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` | your mail provider (port 587 STARTTLS or 465 TLS; GoTrue refuses plain-text auth) |
   | `SMTP_ADMIN_EMAIL` | sender address, e.g. `noreply@example.org` |
   | `SMTP_SENDER_NAME` | `Deen Audio` |
   | `MAILER_TEMPLATES_CONFIRMATION` | URL of `confirmation.html` (step 4) |
   | `MAILER_TEMPLATES_MAGIC_LINK` | URL of `magic_link.html` (step 4) |
   | `MAILER_SUBJECTS_CONFIRMATION` | `Your Deen Audio sign-in code` |
   | `MAILER_SUBJECTS_MAGIC_LINK` | `Your Deen Audio sign-in code` |

4. **Code email templates.** The app signs in with a 6-digit code, so the
   emails must contain `{{ .Token }}` (Supabase's defaults only have a link).
   GoTrue downloads templates from a URL. Either:
   - serve `server/email-templates/*.html` from any web server you already
     run (your site, a static bucket) and use those URLs; or
   - add a sidecar to the service: *Edit Compose File* and append

     ```yaml
       deen-email-templates:
         image: nginx:1.27-alpine
         volumes:
           - ./deen-email:/usr/share/nginx/html:ro
     ```

     then in *Storages* add two file mounts on `deen-email-templates`,
     `/usr/share/nginx/html/confirmation.html` and `…/magic_link.html`, with
     the contents of `server/email-templates/`. Use
     `http://deen-email-templates/confirmation.html` and
     `http://deen-email-templates/magic_link.html` in step 3.
   (First sign-in of a new address uses *confirmation*, later ones
   *magic link*; both show the code.)
5. **Optional trimming.** The app does not use storage, minio, imgproxy,
   edge functions, realtime, analytics or vector. You may remove them in
   *Edit Compose File* to save memory; keep `supabase-db`, `supabase-auth`,
   `supabase-rest`, `supabase-kong`, and `supabase-studio` + `supabase-meta`
   if you want the dashboard. If unsure, leave the template as is.
6. **Deploy**, wait until all services are healthy.
7. **Apply the migration** (see "Migrations" below).
8. **Give the app the server** (see "Connecting the app").

The Studio dashboard is served by Kong behind basic auth
(`SERVICE_USER_ADMIN` / `SERVICE_PASSWORD_ADMIN`). Prefer reaching it only
from your LAN or VPN.

## B. Plain Docker (`server/docker-compose.yml`)

```bash
cd server
cp .env.example .env
./generate-keys.sh >> .env        # passwords, JWT secret, anon + service keys
$EDITOR .env                      # API_EXTERNAL_URL, SITE_URL, SMTP_*
docker compose up -d              # db, auth, rest, kong, email-templates
docker compose --profile studio up -d   # optional dashboard (Kong, basic auth)
```

- Kong listens on `127.0.0.1:8000`; put your TLS reverse proxy (Caddy,
  Traefik, Cloudflare Tunnel) in front and use its HTTPS URL as
  `API_EXTERNAL_URL`.
- The migration in `supabase/migrations/` is applied automatically the
  first time the database volume is created. Later migrations: see below.
- No `container_name` is set, so it runs next to other Supabase stacks.
- Images are pinned to the versions in Supabase's self-hosting compose at
  the time of writing; update them together.

### Testing the stack

`docker-compose.e2e.yml` swaps SMTP for Mailpit and
`test/sync_supabase_e2e_test.dart` runs sign-in by email code, two-device
sync, conflicts, merging, tombstones and account deletion against it:

```bash
cd server
cp .env.example .env && ./generate-keys.sh >> .env
sed -i 's#^API_EXTERNAL_URL=.*#API_EXTERNAL_URL=http://127.0.0.1:54380#; s#^KONG_HTTP_PORT=.*#KONG_HTTP_PORT=54380#' .env
docker compose -p deen-sync-e2e -f docker-compose.yml -f docker-compose.e2e.yml up -d
cd ..
DEEN_SYNC_E2E_URL=http://127.0.0.1:54380 \
DEEN_SYNC_E2E_ANON="$(grep ^ANON_KEY= server/.env | cut -d= -f2-)" \
DEEN_SYNC_E2E_MAILPIT=http://127.0.0.1:54381 \
flutter test test/sync_supabase_e2e_test.dart
docker compose -p deen-sync-e2e -f server/docker-compose.yml -f server/docker-compose.e2e.yml down -v
```

## Migrations

Files in `supabase/migrations/` are applied in name order, once each.

- **Studio:** SQL editor → paste the file → *Run*.
- **psql on the host:**
  `docker exec -i <db container> psql -U postgres -d postgres -v ON_ERROR_STOP=1 < supabase/migrations/20261201000000_sync_tables.sql`
  (Coolify: the db container is `supabase-db-<service id>`; `docker ps | grep supabase-db`.)
- **Supabase CLI:** `supabase db push --db-url postgres://postgres:<password>@<host>:5432/postgres`.

Check: `select * from server_info;` returns `schema_version = 1`, and
`supabase/tests/run_rls_tests.sh` passes locally (pgTAP, Docker).

`supabase/seed.sql` holds local test accounts only. Never apply it to the
real server.

## Connecting the app

Settings → *Account & sync* → *Set up server*: paste the public URL
(`https://sync.example.org`) and the **anon** key (Coolify:
`SERVICE_SUPABASEANON_KEY`; plain Docker: `ANON_KEY` in `.env`). The app
checks `server_info` before saving. The anon key is public by design; row
level security protects the data. Never put the service-role key in the app.

Builds can carry defaults so users only press *Sign in*:

```bash
flutter build linux --release \
  --dart-define=DEEN_SYNC_URL=https://sync.example.org \
  --dart-define=DEEN_SYNC_ANON_KEY=<anon key>
```

## Backups

All user data is in Postgres (the `auth` and `public` schemas).

- **Coolify:** service → `supabase-db` → *Backups* → enable a schedule
  (daily) with an S3-compatible destination (*Settings → S3 Storages*, e.g.
  MinIO on another disk, Backblaze B2). Test a restore once.
- **Plain Docker / extra copy:** a nightly cron on the host:

  ```bash
  docker exec <db container> pg_dump -U postgres -d postgres -Fc \
    --schema=public --schema=auth > /backups/deen-sync-$(date +%F).dump
  find /backups -name 'deen-sync-*.dump' -mtime +30 -delete
  ```

  Restore into a fresh stack with `pg_restore -U postgres -d postgres
  --clean --if-exists`.

The app keeps a full local copy on every device, so a lost server loses no
one's data: after a restore (or a fresh server), devices push everything
again when they sign in.

## Operations

- **Accounts:** Studio → Authentication lists users. Deleting a user there
  deletes their synced rows too (cascade); users can also delete themselves
  in the app.
- **Rate limits:** GoTrue limits code emails (`GOTRUE_RATE_LIMIT_EMAIL_SENT`
  per hour, and one per address per 60 s).
- **Upgrades:** update image tags together, back up first, then
  `docker compose pull && docker compose up -d` (Coolify: *Redeploy*).
- **Privacy:** the server stores only the email address and the synced rows
  (no location, no file paths outside the library-relative track keys, no
  analytics). GoTrue keeps an audit log with IP addresses in
  `auth.audit_log_entries`; prune it if you do not need it.

## Quran Foundation proxy (`qf-proxy/`)

A tiny service that keeps the Quran Foundation API client secret on the
server and forwards only allow-listed GET content endpoints, with caching.
The app points its Quran Foundation base URL at it (no secret in the app).

| variable | default | |
|---|---|---|
| `QF_CLIENT_ID`, `QF_CLIENT_SECRET` | (required) | from the Quran Foundation developer portal |
| `QF_AUTH_URL` | `https://oauth2.quran.foundation` | pre-live: `https://prelive-oauth2.quran.foundation` |
| `QF_API_URL` | `https://apis.quran.foundation` | pre-live: `https://apis-prelive.quran.foundation` |
| `PORT` | `8080` | |
| `CACHE_TTL_SECONDS` | `86400` | content changes rarely |
| `CACHE_MAX_ENTRIES` | `2000` | in memory, least recently used dropped |
| `RATE_LIMIT_PER_MINUTE` | `120` | per client IP (`X-Forwarded-For` aware); `0` = off |
| `ALLOWED_PREFIXES` | chapters, verses/, juzs, quran/, resources/, translations/, tafsirs/, recitations/, chapter_recitations/ | comma-separated, after `/content/api/v4/` |

Requests mirror the upstream layout: `GET <proxy>/content/api/v4/chapters`
→ `GET <QF_API_URL>/content/api/v4/chapters` with `x-auth-token` and
`x-client-id`. Anything else is 404, non-GET is 405; `/healthz` for health
checks. Responses carry `x-cache: HIT|MISS`.

- **Coolify:** *+ New* → *Application* → this Git repo, build pack
  *Dockerfile*, base directory `/server/qf-proxy`, port 8080, domain e.g.
  `https://qf.example.org`; add the two secrets as environment variables
  (mark them *secret*).
- **Docker:** `docker build -t deen-qf-proxy server/qf-proxy` then
  `docker run -d -e QF_CLIENT_ID=… -e QF_CLIENT_SECRET=… -p 127.0.0.1:8081:8080 deen-qf-proxy`.
- **Tests:** `cd server/qf-proxy && dart test` (also run during the image
  build).

Respect the Quran Foundation developer terms: content is fetched when a user
asks for it and stored on their device; the proxy is a cache for the app, not
a public mirror or dataset (keep the rate limit on, and do not publish the
URL as an API).
