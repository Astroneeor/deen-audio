#!/usr/bin/env bash
# Shows on a real stack that sign-in codes cannot be guessed at speed.
#
# Brings the lean stack up under a throwaway project name and ports, then
# checks with curl that
#   1. the gateway stops code guesses for all callers together, whatever
#      X-Forwarded-For says and however many (IPv6) addresses they come from;
#   2. Auth's own per-address limit works behind a trusted proxy (it is
#      skipped entirely when GOTRUE_RATE_LIMIT_HEADER is unset), counts the
#      real client and leaves other clients alone;
#   3. every request that sends an email (code, magic link, sign-up,
#      recovery, resend) is limited per client address, from one budget;
#   4. the sign-up allow-list refuses unknown addresses before any email.
# Removes its own containers and volumes on exit; touches nothing else.
#
# Usage: server/e2e-rate-limit.sh      (needs Docker, curl, openssl)
#        RL_KONG_PORT / RL_MAILPIT_PORT pick the two local ports.
set -euo pipefail
cd "$(dirname "$0")"

PROJECT="deen-sync-rl-$$"
PORT="${RL_KONG_PORT:-55190}"
MAIL="${RL_MAILPIT_PORT:-55191}"
URL="http://127.0.0.1:$PORT"
ENV_FILE="$(mktemp)"
BODY_FILE="$(mktemp)"
PRIVATE="172.16.0.0/12,192.168.0.0/16,10.0.0.0/8"

compose() {
  docker compose -p "$PROJECT" --env-file "$ENV_FILE" \
    -f docker-compose.yml -f docker-compose.e2e.yml "$@"
}
cleanup() {
  compose down -v --remove-orphans >/dev/null 2>&1 || true
  rm -f "$ENV_FILE" "$BODY_FILE"
}
trap cleanup EXIT

# name=value pairs replace the same names in the env file.
set_env() {
  local pair
  for pair in "$@"; do
    sed -i "/^${pair%%=*}=/d" "$ENV_FILE"
    echo "$pair" >> "$ENV_FILE"
  done
}

fail() { echo "FAIL: $*" >&2; exit 1; }

# POST path json [extra curl args] -> prints the status, body in $BODY_FILE.
post() {
  local path="$1" json="$2"; shift 2
  curl -s -o "$BODY_FILE" -w '%{http_code}' -X POST "$URL$path" \
    -H "apikey: $ANON" -H 'content-type: application/json' "$@" -d "$json"
}
guess() { # [extra curl args] -> status of one wrong-code attempt
  post /auth/v1/verify \
    '{"type":"email","email":"victim@example.test","token":"00000000"}' "$@"
}
wait_ready() {
  for _ in $(seq 1 90); do
    if [ "$(curl -s -o /dev/null -w '%{http_code}' -H "apikey: $ANON" \
        "$URL/rest/v1/server_info?select=schema_version")" = 200 ] &&
       [ "$(curl -s -o /dev/null -w '%{http_code}' -H "apikey: $ANON" \
        "$URL/auth/v1/settings")" = 200 ]; then
      return 0
    fi
    sleep 2
  done
  fail "the stack did not come up"
}

cp .env.example "$ENV_FILE"
./generate-keys.sh >> "$ENV_FILE"
ANON="$(grep '^ANON_KEY=' "$ENV_FILE" | cut -d= -f2-)"
set_env "API_EXTERNAL_URL=$URL" "SITE_URL=$URL" "KONG_HTTP_PORT=$PORT" \
  "MAILPIT_PORT=$MAIL" "SIGNUP_ALLOWLIST=true" \
  "E2E_AUTH_OTP_PER_MINUTE=3" "E2E_AUTH_OTP_PER_HOUR=3" \
  "TRUSTED_PROXY_IPS=127.0.0.1" \
  "AUTH_VERIFY_TOTAL_PER_MINUTE=10" "AUTH_VERIFY_TOTAL_PER_HOUR=10"

echo "== starting $PROJECT on $URL"
compose up -d --quiet-pull >/dev/null
wait_ready

# The limits are set to the same number per minute and per hour here, so a
# minute ticking over on a slow machine does not hand out a new allowance.
echo "== 1. gateway ceiling on code guesses (10 here, no trusted proxy)"
codes=""
for _ in $(seq 1 12); do codes="$codes $(guess)"; done
echo "   12 wrong codes:$codes"
case "$codes" in *" 429 429") ;; *) fail "expected 429 after 10 guesses" ;; esac
echo "   body: $(cat "$BODY_FILE")"
grep -q 'API rate limit exceeded' "$BODY_FILE" || fail "not the gateway's 429"
forged="$(guess -H 'X-Forwarded-For: 198.51.100.77')"
echo "   with a forged X-Forwarded-For: $forged"
[ "$forged" = 429 ] || fail "a forged X-Forwarded-For bypassed the limit"

echo "== 1b. the same ceiling against a caller with many IPv6 addresses"
set_env "TRUSTED_PROXY_IPS=$PRIVATE"
compose up -d kong >/dev/null 2>&1
wait_ready
codes=""
for i in $(seq 1 12); do
  codes="$codes $(guess -H "X-Forwarded-For: 2001:db8:1:2::$i")"
done
echo "   12 wrong codes, each from another address in one /64:$codes"
case "$codes" in *" 429 429") ;; *) fail "IPv6 addresses bought more guesses" ;; esac
grep -q 'API rate limit exceeded' "$BODY_FILE" || fail "not the gateway's 429"

echo "== 2. Auth's own limit behind a trusted proxy (gateway ceiling lifted)"
set_env "AUTH_VERIFY_TOTAL_PER_MINUTE=100000" \
  "AUTH_VERIFY_TOTAL_PER_HOUR=100000"
compose up -d kong >/dev/null 2>&1
wait_ready
codes=""; limited=0
for i in $(seq 1 45); do
  # What an appending proxy sends on: the client's forgery, then the client.
  c="$(guess -H "X-Forwarded-For: 10.9.$i.1, 203.0.113.7")"
  codes="$codes $c"
  if [ "$c" = 429 ]; then limited=$((limited + 1)); fi
done
echo "   45 wrong codes from 203.0.113.7:$codes"
[ "$limited" -ge 5 ] || fail "Auth did not rate-limit code guesses"
echo "   body: $(cat "$BODY_FILE")"
other="$(guess -H 'X-Forwarded-For: 203.0.113.8')"
echo "   another client (203.0.113.8): $other"
[ "$other" != 429 ] || fail "one client's guesses locked out another"

echo "== 3. gateway limit on email requests, and the allow-list"
compose exec -T db psql -q -U postgres -d postgres -c \
  "insert into public.signup_allowlist (entry) values ('member@example.test')" \
  >/dev/null
from=(-H 'X-Forwarded-For: 203.0.113.20')
stranger='{"email":"stranger@example.test"}'
unlisted="$(post /auth/v1/otp "$stranger" "${from[@]}")"
echo "   unlisted address: $unlisted $(cat "$BODY_FILE")"
[ "$unlisted" = 403 ] || fail "an unlisted address was not refused"
# The other email endpoints reach Auth by the same route (not a 404).
link="$(post /auth/v1/magiclink "$stranger" "${from[@]}")"
echo "   unlisted address by /magiclink: $link $(cat "$BODY_FILE")"
[ "$link" = 403 ] || fail "/magiclink did not reach Auth's allow-list"
listed="$(post /auth/v1/otp '{"email":"member@example.test"}' "${from[@]}")"
echo "   listed address: $listed"
[ "$listed" = 200 ] || fail "a listed address could not ask for a code"
sleep 1
mails="$(curl -s "http://127.0.0.1:$MAIL/api/v1/messages" \
  | grep -o '"total":[0-9]*' | head -1)"
echo "   emails sent: ${mails#*:} (the stranger got none)"
[ "${mails#*:}" = 1 ] || fail "expected exactly one email"
# Three requests are spent; every email endpoint now answers 429.
for path in otp magiclink signup recover resend; do
  json="$stranger"
  [ "$path" = signup ] && json='{"email":"stranger@example.test","password":"x-Long-enough-1"}'
  [ "$path" = resend ] && json='{"type":"signup","email":"stranger@example.test"}'
  code="$(post "/auth/v1/$path" "$json" "${from[@]}")"
  echo "   a fourth request, /auth/v1/$path: $code"
  [ "$code" = 429 ] || fail "/auth/v1/$path was not limited"
  grep -q 'API rate limit exceeded' "$BODY_FILE" || fail "not the gateway's 429"
done
other="$(post /auth/v1/otp "$stranger" -H 'X-Forwarded-For: 203.0.113.21')"
echo "   another client: $other"
[ "$other" = 403 ] || fail "one client's requests used up another's"
# Other auth requests are not on the email budget.
settings="$(curl -s -o /dev/null -w '%{http_code}' -H "apikey: $ANON" \
  "${from[@]}" "$URL/auth/v1/settings")"
[ "$settings" = 200 ] || fail "/auth/v1/settings was caught by the email limit"

echo "PASS"
