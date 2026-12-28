#!/usr/bin/env bash
#
# Push a notification via ntfy (used by the feedback loop to flag runs
# that produced work: a PR, a UAT deploy, a reply file, or a failure).
#
# Usage: ./scripts/notify.sh "Title" "Body text"
#
# Settings live outside git in ~/.config/bankruptcyclinic/notify.env:
#   NTFY_URL=...    full address with the topic, on our own ntfy server
#   NTFY_TOKEN=...  send token for that server
# Without NTFY_URL the alert goes to NTFY_TOPIC on ntfy.sh. There the topic name
# is the only access control, so it must be random.
#
# Exits 0 when unconfigured so a missing topic never breaks the caller.
set -u

CONF="${NTFY_CONF:-$HOME/.config/bankruptcyclinic/notify.env}"
if [ -z "${NTFY_URL:-}${NTFY_TOPIC:-}" ] && [ -f "$CONF" ]; then
  set -a; . "$CONF"; set +a
fi
if [ -z "${NTFY_URL:-}${NTFY_TOPIC:-}" ]; then
  echo "notify.sh: NTFY_URL and NTFY_TOPIC not set ($CONF missing?) — skipping notification" >&2
  exit 0
fi

TITLE="${1:-BankruptcyClinic}"
BODY="${2:-(no message)}"
URL="${NTFY_URL:-https://ntfy.sh/${NTFY_TOPIC:-}}"
TOKEN=""
[ -z "${NTFY_URL:-}" ] || TOKEN="${NTFY_TOKEN:-}"

curl -fsS --max-time 15 \
  -H "Title: $TITLE" \
  -H "Priority: ${NTFY_PRIORITY:-default}" \
  -H @<([ -z "$TOKEN" ] || printf 'Authorization: Bearer %s\n' "$TOKEN") \
  --data-raw "$BODY" \
  "$URL" > /dev/null \
  || { echo "notify.sh: ntfy POST failed" >&2; exit 0; }
echo "notified: $TITLE"
