#!/bin/bash
set -euo pipefail

ENVIRONMENT=$1
MAX_RETRIES=10
RETRY_INTERVAL=10

if [[ -z "$ENVIRONMENT" ]]; then
  echo "Usage: ./smoke-test.sh <environment>"
  exit 1
fi

# Set the service URL based on environment
case "$ENVIRONMENT" in
  staging)
    BASE_URL="${STAGING_URL:-http://localhost:3000}"
    ;;
  production)
    BASE_URL="${PRODUCTION_URL:-http://localhost:3000}"
    ;;
  *)
    echo "Unknown environment: $ENVIRONMENT"
    exit 1
    ;;
esac

echo "========================================="
echo " Smoke test: $ENVIRONMENT"
echo " URL: $BASE_URL"
echo "========================================="

# ── Health check ──────────────────────────────────────────────────────────────
echo ""
echo "--- Health check ---"
for i in $(seq 1 $MAX_RETRIES); do
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/health" || echo "000")
  if [[ "$STATUS" == "200" ]]; then
    echo "Health check passed (HTTP $STATUS)"
    break
  fi
  echo "Attempt $i/$MAX_RETRIES — got HTTP $STATUS, retrying in ${RETRY_INTERVAL}s..."
  if [[ $i -eq $MAX_RETRIES ]]; then
    echo "Health check FAILED after $MAX_RETRIES attempts"
    exit 1
  fi
  sleep $RETRY_INTERVAL
done

# ── Readiness check ───────────────────────────────────────────────────────────
echo ""
echo "--- Readiness check ---"
STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/ready")
if [[ "$STATUS" != "200" ]]; then
  echo "Readiness check FAILED (HTTP $STATUS)"
  exit 1
fi
echo "Readiness check passed (HTTP $STATUS)"

# ── Response time check ───────────────────────────────────────────────────────
echo ""
echo "--- Response time check ---"
RESPONSE_TIME=$(curl -s -o /dev/null -w "%{time_total}" "$BASE_URL/health")
THRESHOLD=2.0
if (( $(echo "$RESPONSE_TIME > $THRESHOLD" | bc -l) )); then
  echo "Response time too slow: ${RESPONSE_TIME}s (threshold: ${THRESHOLD}s)"
  exit 1
fi
echo "Response time OK: ${RESPONSE_TIME}s"

echo ""
echo "All smoke tests passed for $ENVIRONMENT!"
