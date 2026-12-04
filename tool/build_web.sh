#!/usr/bin/env bash
# Builds the installable web app into build/web, ready to be served from a
# static host. Used by .github/workflows/web.yml and for local builds.
#
#   tool/build_web.sh [--base-href /path/] [--check] [extra `flutter build web` args]
#
#   --base-href   path the site is served under; must start and end with "/".
#                 Default /deen-audio/ (a GitHub Pages project site); use "/"
#                 for a site at the root of its own (sub)domain.
#                 The BASE_HREF environment variable does the same.
#   --check       compile only: skips the pruning and the service-worker
#                 list. For CI on pull requests.
#   anything else is passed to `flutter build web`, e.g.
#                 --dart-define=QF_PROXY_URL=https://...
#
# What it does:
#   1. Fetches sqlite3.wasm for the sqlite3 version locked in pubspec.lock
#      from the sqlite3.dart GitHub release and checks its sha256.
#   2. Compiles tool/drift_worker.dart to web/drift_worker.js.
#   3. `flutter build web --release` (JavaScript build, renderer served from
#      the site itself, not a CDN).
#   4. Removes what the web app never loads and pins the renderer folder and
#      main script to this build.
#   5. Writes build/web/sw.js with the precache list and stamps the build id
#      into index.html (tool/web_precache.py).
#   6. Checks the result: a real precache list, a build id, renderer and
#      fonts served from the site itself.
#
# Needs: flutter, dart, curl, sha256sum, python3.
set -euo pipefail

cd "$(dirname "$0")/.."

# sqlite3.wasm must match the Dart package exactly. When pubspec.lock moves to
# a new sqlite3 version, update both lines (the checksum is that of
# https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-<version>/sqlite3.wasm).
SQLITE3_VERSION="3.1.7"
SQLITE3_WASM_SHA256="3c611e38db0a2609c34a141ccf70c89b407b262c9bf06877c4ba213cf9f3624b"

BASE_HREF="${BASE_HREF:-/deen-audio/}"
CHECK_ONLY=0
FLUTTER_ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --base-href) BASE_HREF="$2"; shift 2 ;;
    --base-href=*) BASE_HREF="${1#--base-href=}"; shift ;;
    --check) CHECK_ONLY=1; shift ;;
    *) FLUTTER_ARGS+=("$1"); shift ;;
  esac
done
case "$BASE_HREF" in
  /*/ | /) ;;
  *) echo "error: --base-href must start and end with '/': $BASE_HREF" >&2; exit 1 ;;
esac

sha256_of() { sha256sum "$1" | cut -d' ' -f1; }
short_hash() { sha256_of "$1" | cut -c1-16; }

# ── 1. sqlite3.wasm ──────────────────────────────────────────────────────────
locked="$(awk '/^  sqlite3:$/ {found=1} found && /^    version:/ {gsub(/"/, "", $2); print $2; exit}' pubspec.lock)"
if [ "$locked" != "$SQLITE3_VERSION" ]; then
  echo "error: pubspec.lock has sqlite3 $locked but tool/build_web.sh pins sqlite3.wasm $SQLITE3_VERSION." >&2
  echo "       Update SQLITE3_VERSION and SQLITE3_WASM_SHA256 in tool/build_web.sh." >&2
  exit 1
fi
if [ ! -f web/sqlite3.wasm ] || [ "$(sha256_of web/sqlite3.wasm)" != "$SQLITE3_WASM_SHA256" ]; then
  echo "Fetching sqlite3.wasm $SQLITE3_VERSION"
  curl --fail --silent --show-error --location --retry 3 \
    --output web/sqlite3.wasm.tmp \
    "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-${SQLITE3_VERSION}/sqlite3.wasm"
  got="$(sha256_of web/sqlite3.wasm.tmp)"
  if [ "$got" != "$SQLITE3_WASM_SHA256" ]; then
    rm -f web/sqlite3.wasm.tmp
    echo "error: sqlite3.wasm checksum mismatch: got $got, expected $SQLITE3_WASM_SHA256" >&2
    exit 1
  fi
  mv web/sqlite3.wasm.tmp web/sqlite3.wasm
fi

# ── 2. drift worker ──────────────────────────────────────────────────────────
flutter pub get
echo "Compiling drift_worker.js"
dart compile js -O4 --no-source-maps -o web/drift_worker.js tool/drift_worker.dart
rm -f web/drift_worker.js.deps web/drift_worker.js.map

# ── 3. flutter build ─────────────────────────────────────────────────────────
# A clean output folder: files pruned or renamed below by an earlier run
# must not linger (Flutter only overwrites).
rm -rf build/web
flutter build web --release \
  --no-web-resources-cdn \
  --no-wasm-dry-run \
  --base-href "$BASE_HREF" \
  --dart-define=SQLITE3_WASM_HASH="$(short_hash web/sqlite3.wasm)" \
  --dart-define=DRIFT_WORKER_HASH="$(short_hash web/drift_worker.js)" \
  ${FLUTTER_ARGS[@]+"${FLUTTER_ARGS[@]}"}

if [ "$CHECK_ONLY" = 1 ]; then
  echo "Web build compiles."
  exit 0
fi

# ── 4. Prune and pin ─────────────────────────────────────────────────────────
out=build/web
# Never loaded by the web app: media_kit's HLS shim (just_audio_web plays
# through an <audio> element), the desktop tray icons, the WebAssembly
# renderers of the --wasm build (skwasm, wimp), Flutter's stub service worker, and flutter.js
# (already inside flutter_bootstrap.js).
rm -rf "$out/assets/packages/media_kit" "$out/assets/assets/tray"
rm -f "$out"/canvaskit/skwasm* "$out"/canvaskit/wimp* \
  "$out"/canvaskit/*.symbols "$out"/canvaskit/chromium/*.symbols
rm -f "$out/flutter_service_worker.js" "$out/flutter.js" "$out/.last_build_id"
find "$out" -name '*.map' -delete

# Flutter's default font must be there (web/fallback-fonts/, see
# web/flutter_bootstrap.js), or the engine's request for it fails on every
# launch.
test -s "$out/fallback-fonts/roboto/v32/KFOmCnqEu92Fr1Me4GZLCzYlKw.woff2" ||
  { echo "error: web/fallback-fonts is missing the default font (tool/subset_fonts.py writes it)" >&2; exit 1; }

# The renderer's files keep their names from one Flutter version to the next,
# and so does main.dart.js. Put the first in a folder named after the engine
# revision and give the second its content hash, so a page from one release
# can never be handed files cached from another (see web/sw.js).
engine="$(sed -n 's/.*"engineRevision":"\([0-9a-f]\{12\}\).*/\1/p' "$out/flutter_bootstrap.js" | head -n1)"
if [ -z "$engine" ]; then
  echo "error: no engineRevision in $out/flutter_bootstrap.js" >&2
  exit 1
fi
mv "$out/canvaskit" "$out/canvaskit-$engine"
main_hash="$(short_hash "$out/main.dart.js")"
sed -i \
  -e "s|canvasKitBaseUrl: 'canvaskit/', // @@CANVASKIT@@|canvasKitBaseUrl: 'canvaskit-$engine/',|" \
  -e '/sourceMappingURL=flutter\.js\.map/d' \
  -e "s|\"mainJsPath\":\"main.dart.js\"|\"mainJsPath\":\"main.dart.js?v=$main_hash\"|" \
  "$out/flutter_bootstrap.js"
grep -q "canvaskit-$engine/" "$out/flutter_bootstrap.js" ||
  { echo "error: could not pin the renderer folder in flutter_bootstrap.js" >&2; exit 1; }
grep -q "main.dart.js?v=$main_hash" "$out/flutter_bootstrap.js" ||
  { echo "error: could not pin main.dart.js in flutter_bootstrap.js" >&2; exit 1; }

# ── 5. Service worker precache list ──────────────────────────────────────────
python3 tool/web_precache.py "$out"

# ── 6. Check the result ──────────────────────────────────────────────────────
# A build that fails any of these would deploy an app that cannot start, does
# not work offline, or fetches its renderer or fonts from another site.
check_failed() { echo "error: $1" >&2; exit 1; }
for f in index.html main.dart.js sqlite3.wasm drift_worker.js sw.js; do
  test -s "$out/$f" || check_failed "$out/$f is missing or empty"
done
if grep -q -e '@@PRECACHE@@' -e '@@BUILD_ID@@' "$out/sw.js"; then
  check_failed "$out/sw.js still has the empty development precache list"
fi
grep -q '<meta name="deen-build" content="[0-9a-f]\{12\}">' "$out/index.html" ||
  check_failed "$out/index.html carries no build id"
if grep -q '@@CANVASKIT@@' "$out/flutter_bootstrap.js"; then
  check_failed "the renderer folder is not pinned in flutter_bootstrap.js"
fi
grep -q "fontFallbackBaseUrl: 'fallback-fonts/'" "$out/flutter_bootstrap.js" ||
  check_failed "flutter_bootstrap.js does not point font lookups at fallback-fonts/"

echo "Built $out for base href $BASE_HREF"
