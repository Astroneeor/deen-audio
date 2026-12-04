# Releasing Deen Audio

Releases are built by GitHub Actions (`.github/workflows/release.yml`) when a
`v*` tag is pushed. The workflow builds every platform and attaches the files
to a **draft** release. Nothing is public until you publish the draft yourself.

| Platform | Artifacts |
|---|---|
| Linux x64 | `deen-audio-<ver>-linux-x64.tar.gz`, `deen-audio_<ver>_amd64.deb`, `deen-audio-<ver>-x86_64.AppImage` |
| Windows x64 | `deen-audio-<ver>-windows-x64.zip` (portable), `deen-audio-<ver>-windows-x64-setup.exe` (Inno Setup) |
| macOS | `deen-audio-<ver>-macos.dmg`, `deen-audio-<ver>-macos.zip` |

A `SHA256SUMS.txt` covering all of them is attached too.

On Windows the `-setup.exe` is the recommended download: it is the smallest
(LZMA2), installs for the current user without an administrator prompt, and
handles upgrades. The `.zip` is the same files for people who do not want an
installer; it stays a plain Deflate zip so Explorer can open it on every
Windows 10 and 11.

## What the workflows check

- `.github/workflows/ci.yml` runs `flutter analyze` and `flutter test` on
  every push and pull request. `release.yml` calls the same file first; no
  platform is built and nothing is uploaded unless it passes.
- The Linux and Windows builds are started in CI
  (`packaging/linux/smoke_test.sh`, `packaging/windows/smoke_test.ps1`). Both
  read the app's log file and require `startup: first frame`, a loaded audio
  backend, and that a second launch exits instead of becoming a second copy.
  Windows is started from the unpacked portable zip, so a file missing from
  the package fails the run.
- The Windows job also checks that the Visual C++ runtime DLLs
  (`msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`), `sqlite3.dll`
  and `libmpv-2.dll` are next to the exe, and both desktop jobs check that
  the Material icon font was tree-shaken
  (`packaging/ci/fix_icon_tree_shaking.sh` explains why that needs a fix on
  Flutter 3.41).

## Cutting a release

1. Bump `version:` in `pubspec.yaml` (for example `0.2.0+2`) and commit it on `main`.
2. Tag the commit. The tag must be `v` + the version without the `+build` part,
   or the workflow fails straight away:

   ```bash
   git switch main && git pull
   git tag -a v0.2.0 -m "Deen Audio 0.2.0"
   git push origin v0.2.0
   ```

3. Watch the run: `gh run watch` (or the Actions tab).
4. Open the draft under **Releases**, check the files, write the notes, and
   press **Publish release** (or `gh release edit v0.2.0 --draft=false`).

Re-running the workflow for the same tag re-uploads the files to the same draft
(`--clobber`). To redo a release from a different commit, delete the draft and
the tag (`git push --delete origin v0.2.0`), then tag again.

## Building the Linux packages locally

```bash
flutter build linux --release
packaging/linux/package.sh          # writes dist/ (gitignored)
```

`package.sh` first strips the engine and plugin libraries in the bundle (in
place; `STRIP=0` skips it), then copies only `build/linux/x64/release/bundle`
plus `packaging/linux/dev.neeorlab.deen_audio.desktop` and the app icon. It builds a
`.deb` when `dpkg-deb` is installed and an AppImage when `appimagetool` is on
`PATH` (or `APPIMAGETOOL=/path/to/appimagetool`). See README.md for the build
packages (`clang cmake ninja-build pkg-config libgtk-3-dev lld ...`).

The Linux packages use the system GTK 3, `libmpv2` and
`libayatana-appindicator3-1` (system tray). The `.deb` declares all three as
dependencies; tar.gz and AppImage users must install them themselves:
without `libmpv2` the app opens but plays no audio, and without
`libayatana-appindicator3-1` it does not start (the tray plugin links it).
Building needs `libayatana-appindicator3-dev`.

## The update check

Desktop builds can ask GitHub whether a newer release is out
(`lib/features/updates/`). It is the only request the app would make without
the user starting a download or playback, so it is **opt-in**: the switch
under Settings → About → "Check for updates" is off on a new install, and
nothing is sent until the user turns it on. When on: one
`GET https://api.github.com/repos/Astroneeor/deen-audio/releases/latest` a
day at most, then a link to the releases page. Nothing is downloaded or
installed. The request reads the **published** latest release, so a draft is
never offered, and pre-releases are ignored.

CLAUDE.md allows `http` for user-initiated downloads only and no third-party
cloud services. Opt-in keeps the check on the user-initiated side of that
rule; turning it on by default would need the owner to record an exception
in CLAUDE.md first.

`DEEN_STORE_BUILD` removes the check and its switch altogether, for a build
an app store will update itself:

```bash
flutter build windows --release --dart-define=DEEN_STORE_BUILD=true
```

Nothing sets it today: `release.yml` and `packaging/` only produce the
direct-download artifacts in the table above, which keep the (opt-in) check.
Add the flag to the build command of any store package (MSIX, Flathub, Snap,
Mac App Store) when one is set up. The web app never checks, with or without
the flag.

## Not done yet (TODO)

- **Code signing.** All artifacts are unsigned. Windows SmartScreen shows
  "Windows protected your PC" (More info, then Run anyway). macOS Gatekeeper
  blocks the app at first launch (right-click the app, choose Open, or run
  `xattr -dr com.apple.quarantine "/Applications/Deen Audio.app"`). Signing
  needs a Windows code-signing certificate and an Apple Developer ID plus
  notarization. Both need repository secrets that the workflow does not use yet.
- **macOS app identifier** is still the Flutter default
  (`com.example.deenAudio`). It decides the data folder, so changing it needs
  the same one-time move that Linux and Windows got
  (`lib/core/storage/legacy_data_dir.dart`). Linux is
  `dev.neeorlab.deen_audio` (`APPLICATION_ID` in `linux/CMakeLists.txt`; the
  desktop-file name, `StartupWMClass` and `APP_ID` in `package.sh` must
  match). Windows takes its data folder from `CompanyName\ProductName` in
  `windows/runner/Runner.rc` (`Deen Audio\Deen Audio`). Do not change either
  again without another move.
- **One copy only.** The Windows runner holds the mutex
  `DeenAudio.SingleInstance` (`windows/runner/single_instance.h`); the
  installer's `AppMutex` uses the same name. Keep them in step. Debug and
  profile builds (`DEEN_AUDIO_DEV_BUILD`, set in both `runner/CMakeLists.txt`
  files) and any build started with `DEEN_AUDIO_ALLOW_SECOND_INSTANCE=1`
  skip the rule, so `flutter run` works next to an installed copy. They keep
  the same application id and data folder on purpose: a separate id would
  move the data folder. Do not set that variable in the smoke tests.

## Decisions that differ from the audit

- **Windows data folder is `%APPDATA%\Deen Audio\Deen Audio`.** The audit's
  verifier preferred a publisher name different from the product name, to
  avoid the doubled folder. `CompanyName` was set to `Deen Audio` to match
  the installer's existing `AppPublisher`; no other publisher name has been
  chosen, and inventing one would put it in the exe properties and the
  installer. This is the owner's call. It is cheap only until this version
  ships: after that, changing `CompanyName` needs another one-time move in
  `lib/core/storage/legacy_data_dir.dart`, plus the paths in
  `packaging/windows/deen_audio.iss` (`[Code]`), `packaging/windows/smoke_test.ps1`
  and the README.
- **Uninstall keeps the user's data and says so.** The audit proposed a
  prompt offering to delete the data folder. The uninstaller instead shows
  a notice with the folder path and deletes nothing: downloads can be
  gigabytes, the folder also holds bookmarks and settings that a signed-out
  user has nowhere else, and a mistaken click in an uninstall prompt cannot
  be undone. Silent uninstalls show nothing.
- **Network-share library folders are refused, not converted.** A share
  saved by v0.1.0 keeps its tracks in the Library (they cannot play); the
  Library header says why at every start until another folder is chosen.
- **App icon** is the default Flutter icon.
- **MSIX** packaging for Windows is not set up.
