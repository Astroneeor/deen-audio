# Privacy

Last updated: 4 December 2026. Covers Deen Audio 0.1.x on desktop (Windows,
Linux) and the web app for phones.

**In short:** no account needed, no ads, no analytics. Everything you do in
the app is stored on your own device. The app contacts another computer only
in the cases listed below, and each time that computer sees your IP address
and what you asked it for. Sign-in is optional; if you use it, your email
address and the items listed under "Optional sign-in and sync" are stored on
a sync server.

This page was written from the code. Items that are not true yet are marked
**Planned** or **Not decided**.

## What is stored on your device

| What | Where |
|---|---|
| Quran text, your bookmarks, last-read position, reading history, playlists, favourites, play history, settings, the index of your audio library | One SQLite file, `deen_audio.sqlite`, in the app's data folder (paths in the [README](README.md#data-locations)) |
| Prayer location (the city you pick from the list inside the app, or the latitude and longitude you type in) | The same file. It is used to calculate prayer times on your device and is **never sent anywhere**, including to the sync server |
| Downloaded recitation, hadith collections, ayah timings, the athan sound | Files in the app's data folder |
| If you sign in: your email address and the sign-in session | The same SQLite file, as plain text. See "Where the session is kept" in [docs/sync-readiness.md](docs/sync-readiness.md) |
| Diagnostic log | `logs/deen_audio.log` in the data folder, about 1 MB at most plus one older file |

The database is not encrypted. Anyone who can read your user account's files,
or a backup of them, can read it.

**Logs stay on your device.** The app never uploads the log. Before a line
is written, three things in it are replaced: your account name in
home-folder paths (the home folder becomes `~`), email addresses, and access
tokens. Everything else stays as it was. That includes the names of files
and folders, whole paths outside your home folder (another drive or a
mounted disk), and the addresses of streamed files, so the log can show
names from your audio library and which recitation you played. If you attach
the log to a bug report, that is your choice; read it first.

The app does not read your contacts, microphone or camera. The desktop app
does not read your position. In the web app, **Use my location** asks the
browser for it once, after the browser's own permission prompt; the answer is
used to set the prayer location on your device and is not sent anywhere by
the app. How the browser works out the position is the browser's business
and may involve its own location service. City search uses a list inside the
app and makes no request. The app has no advertising identifier and no crash
reporter.

## Every network request the app can make

Opening the app, reading the Quran, adhkar, prayer times, your own audio
files, bookmarks and search make **no** network request, with one exception
described below. Four things can happen without a tap:

- sync, while you are signed in;
- the weekly Quran Foundation refresh, in builds that have it and while such
  a set is installed;
- one ayah-timings request after a restart. If the track that was current
  when you closed the app was a streamed recitation, and the timings for that
  reciter and surah are not on your device yet (the first request failed, or
  the app was closed before it finished), the app asks `api.qurancdn.com`
  for them when the Quran screen or the now-playing view is opened,
  whichever surah the reader shows. This happens before you press play. Once the timings are stored it does not happen again;
- the update check, on desktop, **only after you switch it on** under
  Settings, About, "Check for updates". It is off on a new install. When on,
  the app asks GitHub at most once a day whether a newer version is out.

All four are in the table.

Each row below is a host the app can contact. Every host sees your IP
address, the time, and the address of the file or page requested; that is how
the internet works and the app cannot prevent it. The app adds no identifier,
cookie or account detail to these requests (the sync server is the exception:
it gets your session).

| Host | Run by | When | What it can see beyond your IP address |
|---|---|---|---|
| `download.quranicaudio.com` | Quran.com / Quran Foundation | You press play on a recitation that is not on your device (it is streamed), or you download a reciter or surah in **Downloads** | Which reciter and surah you asked for, and how much of the file was fetched |
| `api.qurancdn.com` | Quran.com / Quran Foundation | Once per reciter and surah, when you download it or start streaming it, to fetch the ayah timings used for follow-along. The answer is kept on your device. If it was not stored, the request is made again without a tap after a restart, when the Quran screen shows the surah of the streamed recitation that was current when the app closed | Which reciter and surah |
| `cdn.jsdelivr.net` | jsDelivr (a public file network) | You download an Arabic hadith collection in **Downloads** | Which collection |
| `hadeethenc.com` | HadeethEnc.com | Desktop only. You download the English hadith encyclopedia (one file, then about 450 requests for its categories), or you press its "check for update" / "update" control on the Hadith screen | That you fetched the encyclopedia, and the version you have when you check for an update |
| `upload.wikimedia.org` | Wikimedia Foundation | Desktop only. You download the optional athan recording in **Downloads** | That you fetched that file |
| Quran Foundation API: `apis.quran.foundation`, `oauth2.quran.foundation`, or a proxy named when the app was built | Quran Foundation, or whoever runs the proxy | Only in builds made with Quran Foundation settings; **the published 0.1.x desktop builds have none, so the Quran.com shelf is hidden and no request is made.** Where it is on: when you open that shelf, download a translation, tafsir or word-by-word set, and then **automatically about once a week at launch** while such a set is installed (their terms require the weekly refresh). Remove the set to stop it | Which translations or tafsirs you asked for. Through a proxy, the proxy sees your IP address and Quran Foundation sees only the proxy |
| `api.github.com` | GitHub | Desktop only, and only after you switch on "Check for updates" in Settings (off by default). At most one request a day, when the app opens. Nothing is downloaded or installed; if a newer version is out, Home and About show a link to the releases page | That a copy of the app asked for the latest release. No account, identifier or usage data is sent |
| Your sync server | Whoever runs the server you entered | Only after you set up a server and sign in. See the next section | See the next section |

Things the app does **not** do:

- It does not load web pages inside the app. The links under Settings,
  About (the update notice, "Send feedback" and the entries in "Sources &
  licences") open in your own browser when you tap them, or are copied to
  the clipboard if no browser can be started; from there on the site you
  open sees what any site sees. Source links in Downloads and on the Hadith
  screen are copied to the clipboard.
- It does not download fonts, images or scripts at run time. All fonts are
  inside the app.
- It does not check for app updates unless you switch that on (see the
  `api.github.com` row above). The web app and store builds never check.
- When the app restarts with a streamed recitation in the queue, it does not
  fetch the audio again until you press play. The ayah timings for that
  recitation are the exception described above.

Your operating system, app store or browser may make requests of their own
(for example Windows SmartScreen checking a downloaded installer). Those are
outside the app.

### Building from source

Building the app downloads build tools and libraries (Flutter packages, a
prebuilt SQLite, libmpv pieces, and for the web build `sqlite3.wasm` from
GitHub). That happens on the builder's machine, not on users' devices.

## Optional sign-in and sync

You never need an account. Without one, nothing about you leaves your device
except the requests in the table above.

If you choose **Settings → Account & sync**:

- **The server.** Deen Audio syncs with a self-hosted Supabase server (the
  set-up is in [server/README.md](server/README.md)). The published 0.1.x
  builds have no server built in: you type in a server address and its public
  key, so your data goes to that server and its operator is responsible for
  it. **Planned:** a server run by the maintainer on a home server, with
  sign-up closed or by invitation at first. **Not decided / not yet written
  here:** the country that server is in, and how long it keeps its logs.
- **Connection.** The app only talks to an `https://` server. Plain `http://`
  is accepted for a server on the same computer, or on your own private
  network after you confirm it.
- **Sign-in** is a one-time code sent to your email address. There is no
  password. The server stores your email address and sends the code through
  the mail provider its operator configured, which therefore also sees your
  address.
- **What is synced:** bookmarks (Quran and hadith), playlists and their
  items, favourites and last-played times of tracks, reading history
  (which ayahs, when, for how long), and settings. Tracks are named by their
  path inside your library folder or by catalog id, so those names are
  uploaded; the audio files are not. Each row also carries a random id of
  the installation that last wrote it. The id is made on the device the
  first time it is needed and stays the same for that installation.
- **What is never synced:** your prayer location, audio files, downloaded
  content, file paths outside the library, and the log.
- **When:** while signed in, the app syncs at start, every 10 minutes, when
  it returns to the foreground, and a few seconds after you change something.
- **What the server operator can see:** your email address, all synced rows
  (they are not end-to-end encrypted), your IP address and the times you
  connect. From the installation id on each row, the operator can also see
  how many devices an account uses and which one made each change. The
  server software keeps a sign-in audit log that includes IP addresses.
- **Sign out** (Account options → Sign out) ends the session on this device.
  Your data stays on the device and on the server.
- **Delete your account** (Account options → Delete account…) deletes the
  account and every synced row on the server, straight away. The copy on
  your device stays and keeps working without an account. Server backups
  made before the deletion are outside the app's reach; how long they are
  kept is up to the server's operator.
- **Getting a copy of your data.** Everything synced is also in the SQLite
  file on your device, which you can copy. There is no separate export
  button. If you copy the file while signed in, the copy contains a working
  sign-in session: sign out first if you plan to share it.

## The web app (phones)

The web app is the same code built for a browser. It is **not publicly
hosted yet**.

- **Host. Not decided:** either GitHub Pages (then GitHub, a third party,
  sees the IP address of everyone who opens the app) or the maintainer's own
  server. Whichever host serves the app sees your IP address and the files
  your browser requests, and usually keeps access logs. This page will name
  the host before a public link exists.
- **Service worker cache.** After the first visit, a service worker keeps
  the app's own files in the browser's Cache Storage so it opens offline. It
  caches only files from the app's own site. Requests to other sites
  (recitation audio, timings, hadith, sync) never go through that cache. It
  checks the app's site for a new version when you open it online.
- **Your data in the browser.** The database and downloaded hadith and
  timings files are kept in the browser's storage for that site (OPFS or
  IndexedDB; Settings → About says which). Clearing the site's data in the
  browser erases them.
- **iOS and iPadOS.** Safari erases a site's storage after seven days
  without a visit unless the app was added to the Home Screen. Add it to the
  Home Screen to keep bookmarks and reading history, or sign in so they can
  be restored. Once installed, the app asks the browser to keep its storage;
  the browser may still refuse. This has not been verified on a real iPhone
  yet.
- **Recitation is streamed**, not stored, so each listen contacts
  `download.quranicaudio.com` as in the table above.
- **Not available on web:** the English hadith encyclopedia and the athan
  download (so `hadeethenc.com` and `upload.wikimedia.org` are not
  contacted), your own audio files, notifications, and the log file.
- **No third-party scripts or fonts.** The page loads nothing from other
  sites to start.

## No ads, no analytics

There is no advertising and no analytics or telemetry code in the app, on
any platform. The maintainer learns how many people use it only from public
download counts and, if a sync server is run, from the number of accounts on
it.

## Sensitive data

What you read and listen to in this app says something about your religious
practice. That is why it stays on your device unless you sign in, why the
prayer location is never uploaded, and why the list above names every host.
If you sign in, the operator of the sync server holds that data for you.

This page describes what the software does. It is not legal advice and it is
not a contract.

## Changes and contact

Changes to this page are in the repository's history. Privacy questions:
open an issue on the project's GitHub page, or for something that should not
be public, use the private reporting route in [SECURITY.md](SECURITY.md).
