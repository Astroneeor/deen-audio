#!/usr/bin/env bash
# Packages an existing `flutter build linux --release` output into dist/.
#
#   packaging/linux/package.sh            # tar.gz + .deb (+ AppImage if appimagetool is available)
#
# Everything is copied from build/linux/x64/release/bundle only, plus the
# .desktop file and icon named below. Nothing else from the repository root
# is ever read, so stray files there can never end up in an artifact.
#
# Env:
#   BUNDLE       Flutter bundle dir (default: build/linux/x64/release/bundle)
#   DIST         output dir (default: dist/)
#   VERSION      override the version (default: pubspec.yaml version without +build)
#   APPIMAGETOOL path to appimagetool (default: looked up on PATH; skipped if missing)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE="${BUNDLE:-$ROOT/build/linux/x64/release/bundle}"
DESKTOP_SRC="$ROOT/packaging/linux/dev.neeorlab.deen_audio.desktop"
ICON_SRC="$ROOT/macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png"
DIST="${DIST:-$ROOT/dist}"

APP_ID="dev.neeorlab.deen_audio"  # must match APPLICATION_ID in linux/CMakeLists.txt
PKG="deen-audio"
BIN="deen_audio"                  # BINARY_NAME in linux/CMakeLists.txt

VERSION="${VERSION:-$(sed -n 's/^version:[[:space:]]*\([^+[:space:]]*\).*/\1/p' "$ROOT/pubspec.yaml")}"
[ -n "$VERSION" ] || { echo "could not read version from pubspec.yaml" >&2; exit 1; }
[ -x "$BUNDLE/$BIN" ] || { echo "missing $BUNDLE/$BIN - run 'flutter build linux --release' first" >&2; exit 1; }

# ---------- strip ----------
# Flutter ships its Linux engine with debug info (about 27 MB of the 43 MB
# libflutter_linux_gtk.so), and the SQLite and plugin libraries are not
# stripped either. Done once, in place, before anything is copied: tar.gz,
# .deb and AppImage all get the small files, and the smoke test, which runs
# this bundle, runs exactly what ships. libapp.so (the Dart AOT snapshot) is
# left alone; Flutter strips it itself. STRIP=0 skips this.
if [ "${STRIP:-1}" != "0" ]; then
  command -v strip >/dev/null 2>&1 || { echo "strip not found (install binutils, or set STRIP=0)" >&2; exit 1; }
  before_kb="$(du -sk "$BUNDLE/lib" | cut -f1)"
  find "$BUNDLE/lib" -maxdepth 1 -type f -name '*.so*' ! -name 'libapp.so' \
    -exec strip --strip-unneeded {} +
  echo "stripped $BUNDLE/lib: ${before_kb} KB -> $(du -sk "$BUNDLE/lib" | cut -f1) KB"
fi

ARCH_DEB="amd64"
ARCH_APPIMAGE="x86_64"
STAGE="$DIST/staging"
rm -rf "$STAGE"
mkdir -p "$STAGE" "$DIST"

# ---------- tar.gz (portable bundle) ----------
TAR_DIR="$STAGE/$PKG-$VERSION-linux-x64"
mkdir -p "$TAR_DIR"
cp -a "$BUNDLE/." "$TAR_DIR/"
cp "$DESKTOP_SRC" "$TAR_DIR/$APP_ID.desktop"
cp "$ICON_SRC" "$TAR_DIR/$PKG.png"
tar -C "$STAGE" -czf "$DIST/$PKG-$VERSION-linux-x64.tar.gz" "$(basename "$TAR_DIR")"
echo "built $DIST/$PKG-$VERSION-linux-x64.tar.gz"

# ---------- .deb ----------
if command -v dpkg-deb >/dev/null 2>&1; then
  DEB="$STAGE/deb"
  mkdir -p "$DEB/DEBIAN" "$DEB/opt/$PKG" "$DEB/usr/bin" \
           "$DEB/usr/share/applications" "$DEB/usr/share/icons/hicolor/256x256/apps"
  cp -a "$BUNDLE/." "$DEB/opt/$PKG/"
  ln -s "/opt/$PKG/$BIN" "$DEB/usr/bin/$PKG"
  cp "$DESKTOP_SRC" "$DEB/usr/share/applications/$APP_ID.desktop"
  cp "$ICON_SRC" "$DEB/usr/share/icons/hicolor/256x256/apps/$PKG.png"
  SIZE_KB="$(du -sk "$DEB" | cut -f1)"
  cat > "$DEB/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: sound
Priority: optional
Architecture: $ARCH_DEB
Installed-Size: $SIZE_KB
Depends: libgtk-3-0t64 | libgtk-3-0, libmpv2, libayatana-appindicator3-1 | libappindicator3-1
Maintainer: Deen Audio <noreply@users.noreply.github.com>
Homepage: https://github.com/Astroneeor/deen-audio
Description: Offline-first Islamic desktop audio player
 Quran reader and recitation player, morning/evening adhkar with tasbih
 counter, and a local halal audio library. Works fully offline.
EOF
  chmod -R u+rwX,go+rX,go-w "$DEB"
  if command -v fakeroot >/dev/null 2>&1; then
    fakeroot dpkg-deb --build "$DEB" "$DIST/${PKG}_${VERSION}_${ARCH_DEB}.deb" >/dev/null
  else
    dpkg-deb --root-owner-group --build "$DEB" "$DIST/${PKG}_${VERSION}_${ARCH_DEB}.deb" >/dev/null
  fi
  echo "built $DIST/${PKG}_${VERSION}_${ARCH_DEB}.deb"
else
  echo "dpkg-deb not found - skipping .deb" >&2
fi

# ---------- AppImage ----------
APPIMAGETOOL="${APPIMAGETOOL:-$(command -v appimagetool || true)}"
if [ -n "$APPIMAGETOOL" ] && [ -x "$APPIMAGETOOL" ]; then
  APPDIR="$STAGE/$PKG.AppDir"
  mkdir -p "$APPDIR/usr/bin"
  cp -a "$BUNDLE/." "$APPDIR/usr/bin/"
  cp "$DESKTOP_SRC" "$APPDIR/$APP_ID.desktop"
  cp "$ICON_SRC" "$APPDIR/$PKG.png"
  cat > "$APPDIR/AppRun" <<EOF
#!/bin/sh
HERE="\$(dirname "\$(readlink -f "\$0")")"
exec "\$HERE/usr/bin/$BIN" "\$@"
EOF
  chmod +x "$APPDIR/AppRun"
  # Uses the host's GTK 3, libmpv and libayatana-appindicator3 (not
  # bundled), same as the tar.gz.
  ARCH="$ARCH_APPIMAGE" APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGETOOL" --no-appstream \
    "$APPDIR" "$DIST/$PKG-$VERSION-$ARCH_APPIMAGE.AppImage"
  echo "built $DIST/$PKG-$VERSION-$ARCH_APPIMAGE.AppImage"
else
  echo "appimagetool not found - skipping AppImage" >&2
fi

rm -rf "$STAGE"
( cd "$DIST" && sha256sum -- *.tar.gz *.deb *.AppImage 2>/dev/null > SHA256SUMS-linux.txt || true )
ls -l "$DIST"
