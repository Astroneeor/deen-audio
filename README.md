# Deen Audio

A calm, offline-first home for Quran, adhkar and your own halal audio, on
your computer. Open it, press play, and get on with remembrance.

Free and open source. No ads. No account needed. No analytics.

Desktop app for Windows and Linux, plus an installable web app for phones
(in progress). Version 0.1.x is a pre-release.

- [PRIVACY.md](PRIVACY.md): what is stored, and every network request the app can make
- [CONTENT-LICENSES.md](CONTENT-LICENSES.md): where the texts, audio and fonts come from and on what terms (they are not under the GPL)
- [SECURITY.md](SECURITY.md): how to report a vulnerability
- [LICENSE](LICENSE): the code is GPL-3.0

## Features

- **Quran reader**: Uthmani text in the Amiri Quran font, English translation toggle, bookmarks, search (`Ctrl+K`), reading history, last-read position restored on relaunch. Works with no internet.
- **Recitation**: five reciters. Press play on a surah and it streams straight away; nothing has to be downloaded first. Download a reciter or a surah in **Downloads** to keep it offline. The reader follows the recitation ayah by ayah, and any ayah or range can be looped for hifz.
- **Adhkar**: Hisn al-Muslim in Arabic, by chapter, with a tasbih counter.
- **Hadith**: optional downloads (Arabic collections; an English encyclopedia on desktop), with search and bookmarks.
- **Prayer times**: calculated on your device for a city you pick from an offline list (or coordinates you enter), with an optional chime or athan and a qiblah direction. Times are calculated; follow your local mosque.
- **Your own audio**: scan a folder of MP3, M4A, FLAC, OGG, AAC, WAV or Opus files; playlists and favourites. The app ships no music.
- **Player**: persistent player bar, queue, shuffle, repeat, speed, sleep timer, volume; OS media controls (Linux MPRIS, Windows SMTC).
- **Desktop shell**: remembers its window, hides to the system tray, runs as a single copy, keyboard shortcuts.
- **Optional sign-in and sync** of bookmarks, playlists and settings with a self-hosted server ([server/README.md](server/README.md)). Everything works without it.

## Install

Download a build from the project's GitHub Releases page.

- **Windows**: the installer or the portable zip. Builds are not code-signed yet, so Windows may warn before running them.
- **Linux**: `.deb`, AppImage or tar.gz. Playback needs libmpv (`sudo apt install libmpv2`; on other distros the package that ships `libmpv.so.2`). The `.deb` pulls in the tray library; tar.gz and AppImage users install `libayatana-appindicator3-1` themselves.

If libmpv is missing the app still opens, and the player bar says so:
"Nothing can play yet. Install libmpv2, then restart Deen Audio."

How releases are cut: [RELEASING.md](RELEASING.md).

## Build from source

Needs Flutter 3.41 or later (Dart 3.11).

```bash
# Linux build tools
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev lld \
  build-essential libayatana-appindicator3-dev libmpv2

flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after a table change in lib/core/database/tables/
flutter run -d linux        # or: -d windows
flutter build linux --release
flutter build windows --release
```

- **Windows** needs Visual Studio 2022 with the *Desktop development with C++* workload.
- **Linux**: `lld` is required when Flutter comes from snap. `build-essential` is used by `media_kit_libs_linux`, which compiles mimalloc on the first build.
- The first build downloads a prebuilt SQLite (the `sqlite3` package's build hook) and, on Linux, the mimalloc source. After that, builds work offline.
- **macOS**: the code builds (`flutter build macos`) and the release workflow makes an unsigned build, but macOS is not a supported target yet.
- The tray icon needs a StatusNotifier host. KDE, XFCE, Cinnamon, MATE and Budgie have one; on GNOME enable the *AppIndicator and KStatusNotifierItem Support* extension. Without a host, closing the window quits instead of hiding.

### Web app (phones)

Phones use an installable web app built from the same code:

```bash
tool/build_web.sh                  # -> build/web, for a site under /deen-audio/
tool/build_web.sh --base-href /    # for a site at the root of its own domain
tool/build_web.sh --check          # compile only
```

The script fetches `sqlite3.wasm` (pinned by checksum), builds the app and
writes the service worker's file list, so the installed app opens offline.
Recitation is streamed on the web; your own files, the athan download and
notifications are desktop only. Under 600 px wide the app uses a phone
layout (bottom navigation, one page at a time). It is not publicly hosted
yet and has not been tested on a real phone.
Details: [docs/web-app.md](docs/web-app.md).

### Tests and CI

```bash
flutter analyze
flutter test
node tool/sw_test.mjs       # service worker tests (Node only)
```

GitHub Actions runs `flutter analyze` and the whole test suite on every push
and pull request (`.github/workflows/ci.yml`), and checks that the web build
compiles on pull requests (`web-check.yml`). A version tag runs the same
checks, then builds and smoke-tests the Linux and Windows packages and
drafts a release with checksums (`release.yml`).

## Content

The Quran text, an English translation, the Arabic adhkar and all fonts ship
with the app. Recitation, hadith and the athan are fetched from their
sources only when you ask. The sources, their terms and the open questions
are in [CONTENT-LICENSES.md](CONTENT-LICENSES.md); the same credits are in
Settings → About.

**The app never edits a source text.** The Quran text is byte-for-byte what
[Tanzil](https://tanzil.net) publishes (Uthmani, version 1.1, CC BY 3.0,
changes not allowed). Never edit the JSON files by hand.

To regenerate the Quran files after a Tanzil update:

```bash
mkdir /tmp/quran-dl && cd /tmp/quran-dl
curl -L -o tanzil-uthmani-default.txt \
  "https://tanzil.net/pub/download/index.php?marks=true&sajdah=true&tatweel=true&quranType=uthmani&outType=txt-2&agree=true"
curl -L -o tanzil-en-sahih.txt https://tanzil.net/trans/en.sahih
curl -L -o tanzil-quran-data.xml https://tanzil.net/res/text/metadata/quran-data.xml

cd <repo root>
python3 -I tools/build_quran_assets.py /tmp/quran-dl assets/quran
flutter test test/quran_assets_test.dart
```

The converter pins the SHA-256 of the source files and refuses changed ones
unless `--allow-new-version` is passed. Then bump
`QuranRepository.dataVersion`; installs re-seed on next launch and keep
their bookmarks.

`assets/catalog/catalog.json` lists what the app can stream or download
(reciters, hadith collections, the athan), with each file's address and
size. A download whose size differs is rejected. Downloads are stored under
the data folder in `audio/<pack id>/` and resume after an interruption.

### Your own audio

Pick any folder in Library → **Scan Folder**. Sub-folder names set the type:

| Folder name contains | Type |
|---|---|
| `quran` | Quran |
| `adhkar`, `dhikr`, `azkar` | Adhkar |
| `noise`, `ambient`, `white` | White noise |
| anything else | Nasheed |

The parent folder's name becomes the artist (for example
`~/HalalAudio/Quran/MisharyAlafasy/001.mp3`).

## Keyboard shortcuts

| Key | Action |
|---|---|
| `Space` | Play / pause |
| `←` / `→` | Seek back / forward 10 s |
| `N` / `P` | Next / previous track |
| `S` / `R` | Shuffle / repeat |
| `M` | Mute |
| `Ctrl+B` | Collapse / expand the sidebar |
| `Ctrl+K` / `Ctrl+F` | Quran search |
| `?` | Show all shortcuts |
| `Esc` | Close the top layer (search, queue, now playing) |

Playback shortcuts are off while a text field has focus.

## Window, tray and single instance

- The window reopens at the size and position it had, per display, and
  maximised if it was. Minimum size 880 × 560.
- Closing the window hides Deen Audio to the system tray while
  **Settings → Desktop → Keep running in tray** is on (the default), so
  athan and recitation carry on. The tray menu has Show/Hide, the current
  track, Play/Pause, Next, Previous and **Quit**. With the setting off, or
  on a desktop without a tray, closing quits.
- **Only one copy runs.** Starting Deen Audio again shows the window of the
  copy that is already running, which may be hidden in the tray.
- Debug and profile builds are left out of that rule, so `flutter run`
  starts while an installed copy sits in the tray; both then share one data
  folder. A release build does the same with
  `DEEN_AUDIO_ALLOW_SECOND_INSTANCE=1` in its environment.

## Data locations

| Platform | Path |
|---|---|
| Linux | `~/.local/share/dev.neeorlab.deen_audio/` |
| Windows | `%APPDATA%\Deen Audio\Deen Audio\` |
| Web app | the browser's storage for the app's site |

**The app id changed after 0.1.0** (from `com.example.deen_audio` to
`dev.neeorlab.deen_audio`). Version 0.1.0 kept its data in
`~/.local/share/com.example.deen_audio/` on Linux and
`%APPDATA%\com.example\deen_audio\` on Windows. The first start of a newer
version moves that folder to the path above (a rename; nothing is copied,
and a symlinked folder stays a symlink). If the move fails, the app says so
and does not start on an empty database.

The folder holds the SQLite database `deen_audio.sqlite` (Quran text,
library index, bookmarks, reading history, settings), downloaded files, and
the log.

**Logs.** A diagnostic log is kept in the `logs` subfolder
(`deen_audio.log`, about 1 MB at most, plus one older file): start-up steps
and errors. The account name in home-folder paths, email addresses and
access tokens are replaced; file and folder names, paths outside the home
folder and the addresses of streamed files remain, so read it before
sharing it. It never leaves your device unless you send it. **Settings → About → Open log
folder** opens it, and the screen shown when the app cannot start names the
folder. If the data folder cannot be written, the log goes to
`deen_audio/logs` in the system temp folder.

Uninstalling on Windows removes the program only; the data folder is kept,
and the uninstaller says where it is.

## Contributing

Read [CLAUDE.md](CLAUDE.md) for the architecture and coding rules. Report
bugs and text errors as GitHub issues; report security problems privately
([SECURITY.md](SECURITY.md)).

This is a sadaqah jariyah project. No scholar or institution has reviewed or
endorsed it.
