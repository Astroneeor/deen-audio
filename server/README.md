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

Either way you then: apply the migrations, set up SMTP and the code email,
decide who may sign up and check the rate limits ("Sign-in security"), give
the app the URL and anon key, and set up backups.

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
   | `DISABLE_SIGNUP` | `false`, or `true` for a private server (see "Who may sign up") |
   | `MAILER_OTP_EXP` | `600` (the code lives 10 minutes; `GOTRUE_MAILER_OTP_EXP` on the auth service) |
   | `MAILER_OTP_LENGTH` | `8` (`GOTRUE_MAILER_OTP_LENGTH`) |
   | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` | your mail provider (port 587 STARTTLS or 465 TLS; GoTrue refuses plain-text auth) |
   | `SMTP_ADMIN_EMAIL` | sender address, e.g. `noreply@example.org` |
   | `SMTP_SENDER_NAME` | `Deen Audio` |
   | `MAILER_TEMPLATES_CONFIRMATION` | URL of `confirmation.html` (step 4) |
   | `MAILER_TEMPLATES_MAGIC_LINK` | URL of `magic_link.html` (step 4) |
   | `MAILER_SUBJECTS_CONFIRMATION` | `Your Deen Audio sign-in code` |
   | `MAILER_SUBJECTS_MAGIC_LINK` | `Your Deen Audio sign-in code` |

   The template passes only some variables on to the containers. The
   sign-in limits are not among the ones it is known to pass, so add them
   by hand: *Edit Compose File*, then under `supabase-auth` → `environment`

   ```yaml
         GOTRUE_MAILER_OTP_EXP: 600
         GOTRUE_MAILER_OTP_LENGTH: 8
         GOTRUE_RATE_LIMIT_HEADER: X-Real-IP
         GOTRUE_RATE_LIMIT_VERIFY: 30
         GOTRUE_RATE_LIMIT_OTP: 30
         GOTRUE_RATE_LIMIT_TOKEN_REFRESH: 150
         GOTRUE_SECURITY_REFRESH_TOKEN_ROTATION_ENABLED: "true"
         GOTRUE_SECURITY_REFRESH_TOKEN_REUSE_INTERVAL: 10
   ```

   and under `supabase-kong` → `environment`

   ```yaml
         KONG_TRUSTED_IPS: 172.16.0.0/12,192.168.0.0/16,10.0.0.0/8
         KONG_REAL_IP_HEADER: X-Forwarded-For
         KONG_REAL_IP_RECURSIVE: "on"
   ```

   Without `GOTRUE_RATE_LIMIT_HEADER` Auth applies **no** per-client limit
   at all, and a sign-in code can be guessed by trying them all. Narrow
   `KONG_TRUSTED_IPS` to the subnet of Coolify's proxy network if other
   containers you do not control share it. The template's gateway has none
   of the limits in "Sign-in security → Rate limits" (those are in this
   repo's `volumes/api/kong.yml`), so on Coolify only Auth's per-address
   limits apply and a caller with many IPv6 addresses is not slowed down:
   keep the 8-digit, 10-minute code, and either serve the hostname on IPv4
   only or copy the `rate-limiting` plugin entries into the template's
   Kong config (and add `rate-limiting` to `KONG_PLUGINS`). This was
   written from the template's documentation, not tested on a Coolify
   install: after deploying, run the check in "Sign-in security → Checking
   it" against your URL and make sure you see `429`.
4. **Code email templates.** The app signs in with a numeric code (8 digits
   with the settings above; the app's field takes 6 to 10), so the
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
7. **Apply the migrations** (see "Migrations" below).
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
- The migrations in `supabase/migrations/` are applied automatically, in
  order, the first time the database volume is created. Later migrations:
  see below. (A new migration file also needs its own mount line in
  `docker-compose.yml`.)
- Sign-in codes are 8 digits, live 10 minutes and are rate-limited at the
  gateway and in Auth; see "Sign-in security" before you expose the
  server, and set `TRUSTED_PROXY_IPS` to your proxy's address there.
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

`server/e2e-rate-limit.sh` checks the sign-in limits on a real stack: it
starts one under a throwaway project name on ports 55190/55191, shows with
curl that code guesses and every email-sending request get `429`, that a
forged `X-Forwarded-For` or a pile of IPv6 addresses does not help, and
that the allow-list refuses strangers before any email is sent, then
removes its containers and volumes.

## Migrations

Files in `supabase/migrations/` are applied in name order, once each.

- **Studio:** SQL editor → paste the file → *Run*.
- **psql on the host**, one file at a time, oldest first:
  `docker exec -i <db container> psql -U postgres -d postgres -v ON_ERROR_STOP=1 < supabase/migrations/<file>.sql`
  (Coolify: the db container is `supabase-db-<service id>`; `docker ps | grep supabase-db`.)
- **Supabase CLI:** `supabase db push --db-url postgres://postgres:<password>@<host>:5432/postgres`.

| file | what it adds |
|---|---|
| `20261201000000_sync_tables.sql` | the sync tables, row level security, `delete_my_account`, `server_info` |
| `20261202000000_hadith_bookmarks.sql` | hadith bookmarks (`schema_version` 2) |
| `20261204000000_signup_allowlist.sql` | the sign-up allow-list and a row cap per account and table (no change for the app) |

Check: `select * from server_info;` returns `schema_version = 2`,
`select to_regclass('public.signup_allowlist');` is not null, and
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

The app only talks to an `https://` address. Plain `http://` is accepted
for a server on the same computer (`localhost`, `127.0.0.1`), and for a
private-network address (`192.168.x.x`, `10.x.x.x`, `*.local`, …) after the
user ticks a box saying the server is on their own network; anything else
is refused, because the sign-in code and the session would travel in the
clear.

## Sign-in security

Sign-in is a code sent by email. Whoever can guess the code within its
lifetime gets the account, and the gateway address and anon key are public
by design, so the server has to make guessing hopeless and abuse dull.
The plain-Docker stack does this out of the box; on Coolify add the
variables from step 3.

### The code

`MAILER_OTP_LENGTH=8` and `MAILER_OTP_EXP=600`: a hundred million
possibilities, ten minutes. Asking for a new code replaces the old one.
Do not go back to 6 digits or an hour; the limits below only slow a single
address down, and it is the short-lived long code that defeats an attacker
with many addresses.

### Rate limits

Two layers. The gateway counts code guesses for all callers together and
email requests per client address; Auth counts per client address.

| where | what | default | setting |
|---|---|---|---|
| gateway (Kong) | code guesses, `/auth/v1/verify`, **all callers together** | 30 a minute, 300 an hour | `AUTH_VERIFY_TOTAL_PER_MINUTE`, `AUTH_VERIFY_TOTAL_PER_HOUR` |
| gateway (Kong) | requests that send an email: `/auth/v1/otp`, `/magiclink`, `/signup`, `/recover`, `/resend`, one budget per client address | 3 a minute, 10 an hour | `AUTH_OTP_PER_MINUTE`, `AUTH_OTP_PER_HOUR` |
| gateway (Kong) | any other auth request, per client address | 60 a minute | `AUTH_PER_MINUTE` |
| Auth (GoTrue) | code guesses, per client address | 30 per 5 minutes | `RATE_LIMIT_VERIFY` |
| Auth (GoTrue) | code requests, per client address | 30 per 5 minutes | `RATE_LIMIT_OTP` |
| Auth (GoTrue) | token refreshes, per client address | 150 per 5 minutes | `RATE_LIMIT_TOKEN_REFRESH` |
| Auth (GoTrue) | code emails, whole server | 30 an hour | `RATE_LIMIT_EMAIL_SENT` |
| Auth (GoTrue) | code emails to one address | one per 60 s | `SMTP_MAX_FREQUENCY` |

Auth's per-client limits only exist because the compose file sets
`GOTRUE_RATE_LIMIT_HEADER: X-Real-IP`; without a header GoTrue skips them
silently. `X-Real-IP` is written by Kong and cannot be set by the caller.
(`X-Forwarded-For` would be wrong here: Kong appends to whatever the caller
sent, and GoTrue reads the first entry.)

**Why the guess limit is a total.** A limit per address means nothing to a
caller with many addresses, and one ordinary IPv6 connection has 2^64 of
them (Kong and Auth both count the full address, not the /64). So the
gateway's limit on `/auth/v1/verify` does not look at the address at all:
at 300 guesses an hour against a hundred million codes that live ten
minutes, guessing stays hopeless wherever it comes from. The price is that
someone who keeps sending wrong codes can use the total up, and then
nobody can finish a new sign-in until they stop; people already signed in
are not affected, and no data is at risk. Raise the two numbers for a
server with many users (a sign-in is one request), not to make room for
retries.

The per-address budget for email requests matters for the shared budget:
without it one client could use up the server's 30 emails an hour, which
blocks everyone's sign-in and mails strangers from your SMTP account. It
covers every Auth endpoint that mails an address the caller names, not
only the one the app uses. **What it does not stop:** a caller with many
addresses (the same IPv6 case, or a botnet) gets a fresh budget from each,
so it can still spend the 30 emails an hour. The whole-server cap bounds
that at 30 emails and an hour without new codes; the allow-list or closed
sign-up (below) is what keeps those emails from going to strangers. If
that matters to you and your users have IPv4, publish the sync hostname
without an AAAA record.

A family behind one home router shares one address, so keep the numbers
roomy enough for a few sign-ins in a row. The gateway counters are in
memory: restarting Kong resets them.

### The client address behind your reverse proxy

A limit per client only works if the gateway knows the client. Behind
Traefik, Caddy or a tunnel every connection comes from the proxy, and the
real address is in `X-Forwarded-For`. `TRUSTED_PROXY_IPS`
(`KONG_TRUSTED_IPS`) says whose `X-Forwarded-For` is believed; Kong then
takes the right-most entry that is not itself a trusted address.

- **Default `127.0.0.1`: nobody is believed.** Every caller is counted as
  the address that connects to Kong. With a proxy in front that is the
  proxy for everyone, so all clients share one allowance: nothing can be
  forged, but one abuser can use up everybody's email requests. This is
  also the only right value with **no proxy** (`KONG_BIND=0.0.0.0` on a
  home network).
- **With a proxy, set it to the proxy's address as Kong sees it**, or the
  subnet of the Docker network the two share, e.g. `172.18.0.0/16`
  (`docker compose logs kong` shows the connecting address at the start of
  each access line). Each client then has its own allowance.
- **Never list a network whose machines can reach Kong themselves.** A
  caller inside a trusted range that connects straight to Kong (your LAN
  with `KONG_BIND=0.0.0.0`, another container on the same Docker network)
  is believed, and can invent a new address for every request: a fresh
  email budget and a fresh Auth allowance each time. Only the total on
  code guesses still holds against it. Listing all private ranges
  (`10.0.0.0/8,172.16.0.0/12,192.168.0.0/16`) is therefore only safe when
  Kong is bound to `127.0.0.1` and nothing untrusted shares its Docker
  network.
- **Make the proxy overwrite the header** rather than append to it.
  Traefik and Caddy do this by default for clients they do not trust.
  nginx: `proxy_set_header X-Forwarded-For $remote_addr;` (not
  `$proxy_add_x_forwarded_for`). With an appending proxy, a client whose
  own address is in a trusted range could still invent addresses.
- A value that trusts too little is safe but blunt (one shared
  allowance). A value that trusts too much is not safe: see above.

### Who may sign up

| setting | effect |
|---|---|
| `DISABLE_SIGNUP=false`, `SIGNUP_ALLOWLIST=false` | open: anyone who knows the address and anon key can make an account (default, so a fresh install works) |
| `SIGNUP_ALLOWLIST=true` | new accounts only for addresses in `public.signup_allowlist`; people sign up by themselves in the app |
| `DISABLE_SIGNUP=true` | no new accounts; you create each one |

For a family or community server use the allow-list (recommended) or
closed sign-up. Both refuse an unknown address **before** an email goes
out, so strangers cannot make your server send mail.

Allow-list (needs the third migration; SQL editor in Studio, or psql):

```sql
insert into public.signup_allowlist (entry, note) values
  ('aisha@example.org', 'sister'),
  ('@family.example.org', 'everyone at this domain');
delete from public.signup_allowlist where entry = 'aisha@example.org';
```

Entries are lower-case. Removing an entry does not remove an account that
already exists (delete the user in Studio → Authentication for that). On
Coolify add to `supabase-auth`: `GOTRUE_HOOK_BEFORE_USER_CREATED_ENABLED:
"true"` and `GOTRUE_HOOK_BEFORE_USER_CREATED_URI:
pg-functions://postgres/public/hook_signup_allowlist`.

Closed sign-up: create accounts in Studio → Authentication → *Add user*
(tick *Auto Confirm*), or with the service-role key (keep it on the server):

```bash
curl -X POST "$API_EXTERNAL_URL/auth/v1/admin/users" \
  -H "apikey: $SERVICE_ROLE_KEY" -H "Authorization: Bearer $SERVICE_ROLE_KEY" \
  -H 'content-type: application/json' \
  -d '{"email":"aisha@example.org","email_confirm":true}'
```

In both modes the app tells a refused person "This server only accepts
accounts its owner has added."

### Captcha: not used, and why

GoTrue can demand a captcha token (Turnstile or hCaptcha,
`GOTRUE_SECURITY_CAPTCHA_*`) on every sign-in request. **Do not switch it
on:** a captcha is solved in a web page, and the desktop app has no browser
view to show one in (and must keep working with no third-party service),
so with it enabled nobody can sign in from the app. The trade-off is that
an open server relies on rate limits alone against scripted sign-up
attempts from many addresses. That is why the default answer here is
rate limits plus the allow-list: with the allow-list on, a script has
nothing to sign up as, whatever address it comes from. If the server ever
has to be open to the public at scale, captcha support has to be built
into the app first (the web app could show one; the desktop app would need
a browser hand-off).

### Row caps

One account can hold at most 10,000 bookmarks, 50,000 hadith bookmarks,
5,000 settings, 10,000 playlists, 200,000 playlist items, 200,000 track
states and 500,000 reading sessions (third migration), far more than real
use, so a misbehaving client cannot fill the disk. Each row is also
size-checked.

### Checking it

Forty wrong codes in a row must end in `429` (use an address of your own;
nothing is sent):

```bash
for i in $(seq 1 40); do
  curl -s -o /dev/null -w '%{http_code} ' -X POST \
    https://sync.example.org/auth/v1/verify \
    -H 'content-type: application/json' \
    -d '{"type":"email","email":"you@example.org","token":"00000000"}'
done; echo
```

`403` is a refused code, `429` is the limit. If you only ever see `403`,
the limits are not on. Repeat it with `-H 'X-Forwarded-For: 1.2.3.4'`
added: it must still end in `429`. (Wait a minute between the two runs,
and expect real sign-ins to be refused during them: the gateway's guess
limit is shared by everyone.)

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
- **Rate limits:** see "Sign-in security". A burst of `429` in
  `docker compose logs kong` or "over_request_rate_limit" in the auth log
  is someone guessing codes or asking for many emails.
- **Sessions:** refresh tokens rotate; a copied token stops working once
  the real device has used its own, and reuse of an old one ends that
  session. To cut off a lost device, delete the user's sessions in Studio
  (Authentication → the user → *Sign out*), or the user signs out there.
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
| `CACHE_MAX_BYTES` | `67108864` (64 MiB) | most response bytes kept in memory |
| `CACHE_MAX_ENTRY_BYTES` | `2097152` (2 MiB) | larger responses are passed on, not kept |
| `RATE_LIMIT_PER_MINUTE` | `120` | per client address; `0` = off |
| `RATE_LIMIT_MAX_CLIENTS` | `20000` | addresses remembered by the limit (oldest forgotten) |
| `UPSTREAM_PER_MINUTE` | `600` | requests a minute sent on to the Quran Foundation by the whole proxy (cache misses); then `503`. `0` = off |
| `TRUSTED_PROXY_HOPS` | `0` | reverse proxies in front that append to `X-Forwarded-For`: `0` = ignore the header and use the connecting address; `1` behind Coolify's Traefik; `2` behind a CDN and Traefik |
| `ALLOWED_PREFIXES` | chapters, verses/, juzs, quran/, resources/, translations/, tafsirs/, recitations/, chapter_recitations/ | comma-separated, after `/content/api/v4/` |

Requests mirror the upstream layout: `GET <proxy>/content/api/v4/chapters`
→ `GET <QF_API_URL>/content/api/v4/chapters` with `x-auth-token` and
`x-client-id`. Anything else is 404, non-GET is 405; `/healthz` for health
checks. Responses carry `x-cache: HIT|MISS`.

The client for the rate limit is the `X-Forwarded-For` entry added by your
own proxy (counted from the right by `TRUSTED_PROXY_HOPS`), never the
left-most one, which is whatever the caller typed. **Set
`TRUSTED_PROXY_HOPS=1` on Coolify**; left at 0 behind a proxy, every user
shares the proxy's address and one allowance. IPv6 clients are counted per
/64. Query parameters are sorted before caching, so reordering them does
not cause a fresh upstream call; a per-address limit cannot stop someone
with many addresses from asking for ever-new pages, which is what
`UPSTREAM_PER_MINUTE` is for (it protects your API quota).

- **Coolify:** *+ New* → *Application* → this Git repo, build pack
  *Dockerfile*, base directory `/server/qf-proxy`, port 8080, domain e.g.
  `https://qf.example.org`; add the two secrets as environment variables
  (mark them *secret*) and `TRUSTED_PROXY_HOPS=1`.
- **Docker:** `docker build -t deen-qf-proxy server/qf-proxy` then
  `docker run -d -e QF_CLIENT_ID=… -e QF_CLIENT_SECRET=… -p 127.0.0.1:8081:8080 deen-qf-proxy`.
- **Tests:** `cd server/qf-proxy && dart test` (also run during the image
  build).

Respect the Quran Foundation developer terms: content is fetched when a user
asks for it and stored on their device; the proxy is a cache for the app, not
a public mirror or dataset (keep the rate limit on, and do not publish the
URL as an API).
