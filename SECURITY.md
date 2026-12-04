# Security

## Reporting a vulnerability

Please report security problems privately, not in a public issue.

Use GitHub's private reporting: on the repository page open **Security →
Advisories → Report a vulnerability**. Only the maintainer sees the report.
(If that button is missing, private reporting has not been switched on yet:
open an issue that says only "I have a security report" and the maintainer
will arrange a private channel. Do not put details in the issue.)

Helpful in a report:

- what is affected (desktop app and version, web app, sync server set-up,
  proxy, build or release pipeline);
- steps to reproduce, or a proof of concept;
- what an attacker gains;
- whether anyone else knows.

Never attach your `deen_audio.sqlite` file. If you are signed in it holds a
working sign-in session (see [PRIVACY.md](PRIVACY.md)). In the log file,
the account name in home-folder paths, email addresses and access tokens are
replaced. File and folder names, paths outside the home folder and the
addresses of streamed files remain, so read it before sending.

## What to expect

Deen Audio is maintained by one person in spare time. Response is **best
effort**: there is no guaranteed response time and no bug bounty. The aim is
to acknowledge a report within a week, fix confirmed problems in the next
release, and credit the reporter in the release notes unless they prefer
not to be named. Please allow time for a fix before publishing details.

Only the latest release is supported. Fixes are not back-ported.

## In scope

- The desktop app (Windows, Linux) and the web app: anything that lets a
  downloaded file, a catalog entry, a server response or a local file harm
  the user, read their data or run code.
- Sign-in and sync: the client code in `lib/core/sync/` and
  `lib/features/account/`, the database schema and row-level security in
  `supabase/migrations/`, and the server set-up in `server/` (gateway
  configuration, rate limits, sign-up allow-list). One account reading or
  changing another account's data is the most serious case.
- The Quran Foundation proxy in `server/qf-proxy/` (leaking its secret,
  bypassing its allow-list or limits).
- The web app's service worker and storage (`web/`), including anything
  that lets another site read the app's data.
- The build and release pipeline (`.github/workflows/`, `packaging/`,
  `tool/build_web.sh`): tampered downloads, unpinned inputs, leaked secrets.
- A secret committed to the repository.

## Out of scope

- A sync server run by someone else. Report problems with its configuration
  to its operator; report problems in this repository's set-up files here.
- Vulnerabilities in dependencies (Flutter, Supabase, libmpv, SQLite and the
  packages in `pubspec.lock`) that this project cannot fix. Report them
  upstream; do tell us if the app uses them in an exploitable way or needs
  an update.
- Attacks that need an already compromised device or user account on the
  computer. The local database is not encrypted, and
  [docs/sync-readiness.md](docs/sync-readiness.md) says what that does and
  does not protect.
- Denial of service against a server by sheer volume, social engineering,
  and physical access.
- Mistakes in religious texts or translations. Those matter, but they are
  content issues: open a normal issue so they can be checked against the
  source (see [CONTENT-LICENSES.md](CONTENT-LICENSES.md)).

## Known limits

Stated so nobody has to discover them:

- Release builds are not code-signed yet. Checksums are published with each
  release.
- The sign-in session is stored in the app's database file, not in the
  operating system's credential store.
- The web app has not been tested on real phones.
