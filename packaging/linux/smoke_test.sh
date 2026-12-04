#!/usr/bin/env bash
# Starts a built Linux bundle on a virtual display and checks that it really
# came up, using the app's own log file (lib/core/logging):
#
#   1. every shared library the binary needs is found (ldd);
#   2. the app reaches "startup: first frame" and is still running;
#   3. the audio backend (libmpv) loaded;
#   4. starting it a second time does not start a second copy: the second
#      process exits by itself and the first keeps running.
#
#   packaging/linux/smoke_test.sh [bundle dir]
#
# Needs xvfb-run and dbus-run-session (Ubuntu: xvfb, dbus). The app's data
# goes to a temporary XDG_DATA_HOME, so nothing of the user's is touched.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE="${1:-$ROOT/build/linux/x64/release/bundle}"
BIN="$BUNDLE/deen_audio"
[ -x "$BIN" ] || { echo "missing $BIN - run 'flutter build linux --release' first" >&2; exit 1; }

if [ -z "${DEEN_AUDIO_SMOKE_INNER:-}" ]; then
  libs="$(ldd "$BIN")"
  echo "$libs"
  case "$libs" in
    *"not found"*)
      echo "::error::The bundle needs a shared library that is not installed"
      exit 1
      ;;
  esac
  # A private session bus: the single-instance check needs one, and the app
  # must not talk to (or be mistaken for) a copy on the real desktop.
  export DEEN_AUDIO_SMOKE_INNER=1
  exec xvfb-run -a dbus-run-session -- bash "${BASH_SOURCE[0]}" "$BUNDLE"
fi

data="$(mktemp -d)"
export XDG_DATA_HOME="$data/share"
mkdir -p "$XDG_DATA_HOME"

find_log() { find "$XDG_DATA_HOME" -name deen_audio.log 2>/dev/null | head -n 1; }
in_log() {
  local log
  log="$(find_log)"
  [ -n "$log" ] && grep -qF -- "$1" "$log"
}

"$BIN" > "$data/first.txt" 2>&1 &
pid=$!

finish() {
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
  rm -rf "$data"
}
trap finish EXIT

fail() {
  echo "::error::Smoke test: $1"
  echo "----- log file -----"
  local log
  log="$(find_log)"
  if [ -n "$log" ]; then cat "$log"; else echo "(no log file was written)"; fi
  echo "----- output of the first copy -----"
  cat "$data/first.txt" || true
  if [ -f "$data/second.txt" ]; then
    echo "----- output of the second copy -----"
    cat "$data/second.txt" || true
  fi
  exit 1
}

# 2. First frame, within 30 s.
for _ in $(seq 1 60); do
  kill -0 "$pid" 2>/dev/null || fail "the app exited during startup"
  if in_log "startup: first frame"; then break; fi
  sleep 0.5
done
in_log "startup: first frame" || fail "no 'startup: first frame' in the log after 30 s"
sleep 5
kill -0 "$pid" 2>/dev/null || fail "the app exited shortly after its first frame"

# 3. Audio backend.
in_log "startup: audio backend ok" || fail "the audio backend (libmpv) did not load"

# 4. Single instance.
set +e
timeout 20 "$BIN" > "$data/second.txt" 2>&1
rc=$?
set -e
if [ "$rc" -eq 124 ]; then
  fail "a second launch kept running as a second copy"
elif [ "$rc" -ne 0 ]; then
  fail "a second launch exited with code $rc"
fi
kill -0 "$pid" 2>/dev/null || fail "the running copy exited when the app was started again"
frames="$(grep -cF -- "startup: first frame" "$(find_log)")"
[ "$frames" -eq 1 ] || fail "expected one 'first frame' line in the log, found $frames"

echo "Smoke test passed: first frame, audio backend ok, single instance."
