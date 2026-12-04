# The installable web app

Phones use Deen Audio as a web app added to the home screen. It is the same
Flutter code as the desktop app, built for the browser. This page covers how
the web build is put together; the phone layout and audio streaming are
separate pieces of work (see "Not in the web app yet" at the end).

## Build and run

```bash
tool/build_web.sh                    # -> build/web, for a site under /deen-audio/
tool/build_web.sh --base-href /      # for a site at the root of its own domain
tool/build_web.sh --check            # compile only (what pull requests run)
```

The script fetches `sqlite3.wasm` (pinned by sha256 to the `sqlite3` version
in `pubspec.lock`), compiles `tool/drift_worker.dart`, runs `flutter build web
--release --no-web-resources-cdn`, removes files the web app never loads and
writes the service worker's file list and the build id, then checks its own
output (a real file list, a build id in `index.html`, renderer and fonts
served from the site) and fails if anything is missing. `web/sqlite3.wasm` and
`web/drift_worker.js` are build products and are not committed.

`flutter run -d chrome` also works once those two files exist (run the script
once); there the service worker has an empty list and does nothing.

To try a build locally, serve `build/web` under the base path, or run the
smoke test, which serves it itself and drives headless Chromium through first
load, reload and an offline reload:

```bash
npm install --prefix build/web_tools/node playwright-core
CHROME=/path/to/chrome NODE_PATH=build/web_tools/node/node_modules node tool/web_check.mjs
```

The service worker has its own tests, which need only Node:

```bash
node tool/sw_test.mjs
```

`.github/workflows/web-check.yml` runs those tests and the compile check on
pull requests. `.github/workflows/web.yml` builds and deploys to GitHub Pages
on pushes to `main`, but only once the owner has switched it on: Settings →
Pages → Source = "GitHub Actions", then the repository variable `WEB_DEPLOY`
= `true`. Until then a push to `main` runs the check only.

## The platform seam

`lib/main.dart` imports `lib/core/platform/platform_io.dart`, or
`platform_web.dart` in a browser. Both expose the same functions: the database
connection, the file store, the database path, the audio backend and the
page's `WebHost`. Nothing else imports either, and nothing that runs on web
may import `dart:io` or call `Platform.*`.

UI asks `platformCapabilitiesProvider` what the platform can do (`hasTray`,
`hasWindowControl`, `canScanFolders`, `canPickFiles`, `canDownloadFiles`,
`hasLocalNotifications`, `hasKeyboardShortcuts`) and leaves out what it
cannot, instead of testing `kIsWeb` in widgets.

## Storage in the browser

| What | Where | Code |
| --- | --- | --- |
| Database | SQLite compiled to WebAssembly; drift picks OPFS or IndexedDB. Settings → About shows which. | `core/database/connection/web_connection.dart` |
| Files (hadith packs, ayah timings, chime) | OPFS where the page can write to it, otherwise IndexedDB | `core/storage/blob_file_store.dart`, `web/deen_web.js` |
| App itself, for offline launch | Cache Storage, filled by the service worker | `web/sw.js` |

Large recitation audio is not stored on web (`canDownloadFiles` is false),
and the player cannot stream it yet, so the web app has no recitation for
now; the Downloads and Library screens say so.

Two sources need the owner's server before a browser can use them, and are
left out on web until then:

- **HadeethEnc pack.** Its CSV host sends no `Access-Control-Allow-Origin`
  header, so a browser refuses the download. The pack is hidden on the web
  Hadith shelf (`CatalogPack.fetchableInBrowser`); the Arabic collections
  (jsDelivr) are offered. To bring it back, add a pass-through route that
  adds the header and point the pack at it.
- **Quran.com (Quran Foundation).** Shown on web only when the build has
  `QF_PROXY_URL` (`qfAvailableProvider`): the token endpoint refuses
  cross-origin requests and a client secret must never ship in JavaScript.
  Pass it through the `WEB_DART_DEFINES` repository variable.

iOS Safari clears a site's storage after seven days without a visit unless the
site was added to the home screen. Installed, the app asks the browser to keep
its storage (`navigator.storage.persist()`).

## Offline and updates

`web/sw.js` is written by hand (Flutter no longer generates a working one).

- `index.html` comes from the network when there is one (within four
  seconds), from the cache otherwise. It carries the id of the build it
  belongs to (`<meta name="deen-build">`, written by the build script), and
  that decides everything else the page is given.
- A page of the worker's own build gets every file from the cache.
- After a deploy the old worker is still in charge until the update is
  taken. A page of the new build gets none of the old worker's files: they
  come from the new build's cache once its worker has installed, otherwise
  from the network. So new code never runs against an old font list, asset
  list or data file, and the other way round.
- `main.dart.js`, `sqlite3.wasm` and `drift_worker.js` are requested with
  their content hash (`?v=`) and the renderer lives in a folder named after
  the engine revision, so those are shared between builds when unchanged.
- Requests to other sites (recitation audio, APIs, sync), Range requests and
  anything that is not a GET never go through the cache.
- A new release installs in the background and waits. The app then shows
  "Update ready — reload" at the bottom; tapping it switches over. Without a
  tap, the new release takes over the next time the app is opened.

## Fonts

No font is fetched from another site. Flutter's web engine wants a default
font (Roboto) and looks for extra fonts when a character is in none of the
text's families; both lookups are pointed at `fallback-fonts/` on the same
site, which holds a small Latin cut of Noto Sans as the default. The theme lists the
bundled Arabic and Latin families as fallbacks for each other
(`SakinaType.fallback`).

A character that no bundled font has is drawn as an empty box on web (the
desktop borrows a system font). Known cases in the interface today:
`← ↑ → ↓`, `−`, `∞`, `⋯`, `⌘`.

The four Noto Latin fonts are subsets (`tool/subset_fonts.py` lists what is
kept); the Arabic fonts are complete.

## Not verified on a real phone

Built and tested in desktop Chromium only. Still to check on an iPhone and an
Android phone: which storage drift picks, safe-area insets around the notch
and home indicator, the install flow and icons, offline launch from the home
screen, and data still present after a week.

## Not in the web app yet

Known gaps, each someone else's piece of work or a decision for the owner:

- **Recitation.** `LocalTrackSource` only opens files; there is no remote
  track source and nothing builds a track from a catalog URL. Audio work.
  Until it lands the web app is for reading (Quran, adhkar, hadith, prayer
  times).
- **Blocked autoplay.** When a browser refuses `play()` without a tap, the
  player still reports "playing". Audio work, to be fixed with streaming.
- **Phone layout.** Under about 600 px the sidebar and two-pane screens do
  not fit, and there is no 390x844 render test. This is the phone layout
  round; `hasKeyboardShortcuts` is wired up there too.
- **`flutter build web --wasm`.** Fails in `file_picker` 6.2.1 (`dart:html`).
  The build is JavaScript only (`--no-wasm-dry-run`); a `file_picker` bump is
  a dependency change for the owner to approve.
- **File store.** `FileStore.absolute()` returns a name, not something a
  browser can play, and there is no free-space query. Neither matters while
  no audio is stored on web (the files kept are parsed, not played, apart
  from the chime); both are needed for "keep offline" and belong with it.
- **Other tabs during an update.** Taking the update reloads the tab that
  was tapped. Another tab still open on the old build keeps running it under
  the new worker until it is reloaded.
