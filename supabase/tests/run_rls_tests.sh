#!/usr/bin/env bash
# Runs the migrations and the pgTAP RLS tests against a throwaway
# supabase/postgres container (the image ships the auth schema and pgTAP).
# Usage: supabase/tests/run_rls_tests.sh   (needs Docker; port 54399 free)
set -euo pipefail
cd "$(dirname "$0")/.."
IMAGE="${PG_IMAGE:-supabase/postgres:17.6.1.136}"
NAME="deen-sync-rls-test-$$"
PORT="${PG_PORT:-54399}"
docker run -d --rm --name "$NAME" -e POSTGRES_PASSWORD=postgres \
  -p "127.0.0.1:$PORT:5432" "$IMAGE" >/dev/null
trap 'docker stop "$NAME" >/dev/null' EXIT
psql_in() {
  docker exec -i "$NAME" psql -v ON_ERROR_STOP=1 -q -U postgres -d postgres "$@"
}
ready() {
  [ "$(psql_in -tAc "select pg_has_role('postgres','authenticated','member')
        and to_regclass('auth.users') is not null" 2>/dev/null)" = "t" ]
}
# The image runs its init scripts on a temporary server and then restarts,
# so wait until the roles are granted on a server that stays up.
streak=0
for _ in $(seq 1 120); do
  if ready; then streak=$((streak + 1)); else streak=0; fi
  [ "$streak" -ge 3 ] && break
  sleep 2
done
for f in migrations/*.sql; do
  echo "applying $f"
  psql_in < "$f"
done
out="$(psql_in -t -A < tests/rls_test.sql)"
echo "$out" | grep -E '^(ok|not ok|1\.\.|#)'
if echo "$out" | grep -q '^not ok'; then exit 1; fi
