#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://localhost:1337}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@zerodast.local}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-Admin123!}"
ADMIN_FIRSTNAME="${ADMIN_FIRSTNAME:-ZeroDAST}"
ADMIN_LASTNAME="${ADMIN_LASTNAME:-Admin}"

echo "Waiting for Strapi to be ready..."
for i in $(seq 1 60); do
  if curl -sf "${BASE_URL}/_health" >/dev/null 2>&1; then
    echo "Strapi is ready"
    break
  fi
  echo "Waiting... ($i)"
  sleep 3
done

echo "Registering admin user..."
REGISTER_RESPONSE=$(curl -sS -w "\n%{http_code}" "${BASE_URL}/admin/register-admin" \
  -H "Content-Type: application/json" \
  -d "{\"firstname\":\"${ADMIN_FIRSTNAME}\",\"lastname\":\"${ADMIN_LASTNAME}\",\"email\":\"${ADMIN_EMAIL}\",\"password\":\"${ADMIN_PASSWORD}\"}" 2>&1) || true

HTTP_CODE=$(echo "$REGISTER_RESPONSE" | tail -1)
BODY=$(echo "$REGISTER_RESPONSE" | sed '$d')

if [[ "$HTTP_CODE" == "200" ]] || [[ "$HTTP_CODE" == "201" ]]; then
  echo "Admin user registered"
else
  echo "Register response (${HTTP_CODE}): $(echo "$BODY" | head -c 200)"
  echo "Continuing -- admin may already be registered"
fi

echo "Testing API auth login..."
LOGIN_RESPONSE=$(curl -sS "${BASE_URL}/api/auth/local" \
  -H "Content-Type: application/json" \
  -d "{\"identifier\":\"${ADMIN_EMAIL}\",\"password\":\"${ADMIN_PASSWORD}\"}" 2>&1) || true

if echo "$LOGIN_RESPONSE" | grep -q "jwt"; then
  echo "API auth verified -- JWT obtained"
else
  echo "WARNING: API login response: $(echo "$LOGIN_RESPONSE" | head -c 200)"
  echo "Strapi Users & Permissions plugin user may need separate creation"
fi
