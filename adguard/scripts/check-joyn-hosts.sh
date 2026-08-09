#!/usr/bin/env bash
# Checks whether Joyn-critical hosts are currently blocked by AdGuard Home.
#
# Usage:
#   export AGH_URL="https://adguard.velko-design.de"
#   export AGH_USER="admin"
#   export AGH_PASS="..."
#   ./scripts/check-joyn-hosts.sh

set -euo pipefail

AGH_URL="${AGH_URL:-https://adguard.velko-design.de}"
AGH_USER="${AGH_USER:-}"
AGH_PASS="${AGH_PASS:-}"

HOSTS=(
  www.joyn.de
  api.joyn.de
  auth.joyn.de
  heartbeats.prd.data.s.joyn.de
  ad-client.mediafe-prd.s.joyn.de
  hybrid-prd.ad-prd.s.joyn.de
  yospace.com
  static.t1p-vod-playout-prod.aws.route71.net
  joyn-vod-prd.akamaized.net
  sqrt-5041.de
  ad.71i.de
  usercentrics.eu
  script.ioam.de
  cws.conviva.com
  www.paramountplus.com
  paramountplus.com
  saa.paramountplus.com
  splice.paramountplus.com
  splice-media.paramountplus.com
  dai.google.com
  pubads.g.doubleclick.net
  securepubads.g.doubleclick.net
  imasdk.googleapis.com
  cbsi.com
  dpm.demdex.net
  doubleclick.net
  googlesyndication.com
)

if [[ -z "$AGH_USER" || -z "$AGH_PASS" ]]; then
  echo "Set AGH_USER and AGH_PASS (AdGuard Home login)." >&2
  exit 1
fi

COOKIE_JAR="$(mktemp)"
trap 'rm -f "$COOKIE_JAR"' EXIT

code="$(curl -sS -o /tmp/agh-login.json -w '%{http_code}' \
  -c "$COOKIE_JAR" -b "$COOKIE_JAR" \
  -H 'Content-Type: application/json' \
  -X POST "$AGH_URL/control/login" \
  -d "$(python3 -c 'import json,os; print(json.dumps({"name":os.environ["AGH_USER"],"password":os.environ["AGH_PASS"]}))')")"
export AGH_USER AGH_PASS
if [[ "$code" != "200" ]]; then
  echo "Login failed (HTTP $code)." >&2
  exit 1
fi

blocked=0
printf '%-55s %s\n' "HOST" "RESULT"
printf '%-55s %s\n' "----" "------"

for host in "${HOSTS[@]}"; do
  resp="$(curl -sS -b "$COOKIE_JAR" -c "$COOKIE_JAR" \
    --get "$AGH_URL/control/filtering/check_host" \
    --data-urlencode "name=$host")"
  reason="$(python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("reason", "?"))' <<<"$resp")"
  rule="$(python3 -c 'import json,sys; d=json.load(sys.stdin); rs=d.get("rules") or []; print(rs[0].get("text","") if rs else d.get("rule",""))' <<<"$resp")"
  case "$reason" in
    *White*|*NotFiltered*|*Rewrite*)
      status="OK ($reason)"
      ;;
    *)
      status="BLOCKED ($reason) $rule"
      blocked=$((blocked + 1))
      ;;
  esac
  printf '%-55s %s\n' "$host" "$status"
done

echo
if [[ "$blocked" -gt 0 ]]; then
  echo "$blocked host(s) still filtered — run apply-joyn-allowlist.sh or unblock in the query log."
  exit 2
fi
echo "All checked Joyn hosts are allowed."
