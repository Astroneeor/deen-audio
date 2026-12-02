#!/usr/bin/env bash
# Prints fresh secrets for server/.env: a Postgres password, a JWT secret and
# the anon / service_role API keys signed with it (HS256, 10 years).
# Usage: ./generate-keys.sh >> .env      (needs openssl)
set -euo pipefail

rand() { openssl rand -base64 48 | tr -d '\n/+=' | cut -c1-"$1"; }
b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

jwt() { # role secret
  local header payload now exp sig
  now=$(date +%s)
  exp=$((now + 10 * 365 * 24 * 3600))
  header=$(printf '{"alg":"HS256","typ":"JWT"}' | b64url)
  payload=$(printf '{"role":"%s","iss":"supabase","iat":%d,"exp":%d}' \
    "$1" "$now" "$exp" | b64url)
  sig=$(printf '%s.%s' "$header" "$payload" \
    | openssl dgst -sha256 -hmac "$2" -binary | b64url)
  printf '%s.%s.%s' "$header" "$payload" "$sig"
}

secret=$(rand 48)
echo "POSTGRES_PASSWORD=$(rand 32)"
echo "JWT_SECRET=$secret"
echo "ANON_KEY=$(jwt anon "$secret")"
echo "SERVICE_ROLE_KEY=$(jwt service_role "$secret")"
echo "DASHBOARD_PASSWORD=$(rand 24)"
echo "PG_META_CRYPTO_KEY=$(rand 32)"
