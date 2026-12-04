# The installable web app

Phones use Deen Audio as a web app added to the home screen. It is the same
Flutter code as the desktop app, built for the browser. This page covers how
the web build is put together; the phone layout and audio streaming are
separate pieces of work.

## Build and run

```bash
tool/build_web.sh                    # -> build/web, for a site under /deen-audio/
tool/build_web.sh --base-href /      # for a site at the root of its own domain
tool/build_web.sh --check            # compile only (what pull requests run)
```

The script fetches `sqlite3.wasm` (pinned by sha256 to the `sqlite3` version
in `pubspec.lock`), compiles `tool/drift_worker.dart`, runs `flutter build web
--release --no-web-resources-cdn`, removes files the web app never loads and
writes the service worker's file list. `web/sqlite3.wasm` and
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

`.github/workflows/web.yml` builds and deploys to GitHub Pages on every push
to `main`, and compile-checks pull requests.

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

Large recitation audio is not stored on web (`canDownloadFiles` is false); it
is streamed.

iOS Safari clears a site's storage after seven days without a visit unless the
site was added to the home screen. Installed, the app asks the browser to keep
its storage (`navigator.storage.persist()`).

## Offline and updates

`web/sw.js` is written by hand (Flutter no longer generates a working one).

- `index.html`, `flutter_bootstrap.js`, `deen_web.js` and `manifest.json` come
  from the network when there is one, from the cache otherwise.
- Everything else in the build is served from the cache. `main.dart.js`,
  `sqlite3.wasm` and `drift_worker.js` are requested with their content hash
  (`?v=`) and the renderer lives in a folder named after the engine revision,
  so a page from a new release is never given an older release's code.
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
