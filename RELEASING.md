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

`package.sh` copies only `build/linux/x64/release/bundle` plus
`packaging/linux/com.example.deen_audio.desktop` and the app icon. It builds a
`.deb` when `dpkg-deb` is installed and an AppImage when `appimagetool` is on
`PATH` (or `APPIMAGETOOL=/path/to/appimagetool`). See README.md for the build
packages (`clang cmake ninja-build pkg-config libgtk-3-dev lld ...`).

The Linux packages use the system GTK 3, `libmpv2` and
`libayatana-appindicator3-1` (system tray). The `.deb` declares all three as
dependencies; tar.gz and AppImage users must install them themselves:
without `libmpv2` the app opens but plays no audio, and without
`libayatana-appindicator3-1` it does not start (the tray plugin links it).
Building needs `libayatana-appindicator3-dev`.

## Not done yet (TODO)

- **Code signing.** All artifacts are unsigned. Windows SmartScreen shows
  "Windows protected your PC" (More info, then Run anyway). macOS Gatekeeper
  blocks the app at first launch (right-click the app, choose Open, or run
  `xattr -dr com.apple.quarantine "/Applications/Deen Audio.app"`). Signing
  needs a Windows code-signing certificate and an Apple Developer ID plus
  notarization. Both need repository secrets that the workflow does not use yet.
- **App identifiers** are still the Flutter defaults (`com.example.deen_audio`
  on Linux, `com.example.deenAudio` on macOS). Change them before the first
  public release. The desktop-file name and the window matching
  (`StartupWMClass`) use the Linux one.
- **App icon** is the default Flutter icon.
- **MSIX** packaging for Windows is not set up.
