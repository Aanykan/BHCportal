#!/usr/bin/env bash
# Disables DNS filtering for one AdGuard Home client (recommended for Magenta TV / Joyn).
#
# Usage:
#   export AGH_URL="https://adguard.velko-design.de"
#   export AGH_USER="admin"
#   export AGH_PASS="..."
#
#   ./scripts/disable-filtering-for-client.sh --list
#   ./scripts/disable-filtering-for-client.sh --ip 192.168.1.50 --name "Magenta TV"
#   ./scripts/disable-filtering-for-client.sh --name "Magenta TV"

set -euo pipefail

AGH_URL="${AGH_URL:-https://adguard.velko-design.de}"
AGH_USER="${AGH_USER:-}"
AGH_PASS="${AGH_PASS:-}"
MODE="help"
CLIENT_IP=""
CLIENT_NAME="Magenta TV"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) MODE="list"; shift ;;
    --ip) CLIENT_IP="$2"; MODE="disable"; shift 2 ;;
    --name) CLIENT_NAME="$2"; MODE="disable"; shift 2 ;;
    -h|--help) MODE="help"; shift ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

if [[ "$MODE" == "help" ]]; then
  sed -n '2,12p' "$0"
  exit 0
fi

if [[ -z "$AGH_USER" || -z "$AGH_PASS" ]]; then
  echo "Set AGH_USER and AGH_PASS." >&2
  exit 1
fi

COOKIE_JAR="$(mktemp)"
WORK="$(mktemp -d)"
trap 'rm -rf "$COOKIE_JAR" "$WORK"' EXIT

export AGH_USER AGH_PASS
code="$(curl -sS -o "$WORK/login.json" -w '%{http_code}' \
  -c "$COOKIE_JAR" -b "$COOKIE_JAR" \
  -H 'Content-Type: application/json' \
  -X POST "$AGH_URL/control/login" \
  -d "$(python3 -c 'import json,os; print(json.dumps({"name":os.environ["AGH_USER"],"password":os.environ["AGH_PASS"]}))')")"
if [[ "$code" != "200" ]]; then
  echo "Login failed (HTTP $code)." >&2
  exit 1
fi

api() {
  local method="$1" path="$2"
  shift 2
  curl -sS -c "$COOKIE_JAR" -b "$COOKIE_JAR" \
    -H 'Content-Type: application/json' \
    -X "$method" "$AGH_URL$path" "$@"
}

api GET /control/clients > "$WORK/clients.json"

if [[ "$MODE" == "list" ]]; then
  python3 - "$WORK/clients.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
print("Configured clients:")
for c in data.get("clients") or []:
    ids = ", ".join(c.get("ids") or [])
    filt = "filtering=ON" if c.get("filtering_enabled", True) else "filtering=OFF"
    global_s = "global" if c.get("use_global_settings", True) else "custom"
    print(f"  - {c.get('name')}: [{ids}] {global_s} {filt}")
print("\nAuto clients (seen on network):")
for c in data.get("auto_clients") or []:
    print(f"  - {c.get('name') or '?'} @ {c.get('ip')}")
PY
  exit 0
fi

if [[ -z "$CLIENT_IP" ]]; then
  CLIENT_IP="$(python3 - "$WORK/clients.json" "$CLIENT_NAME" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
name = sys.argv[2]
for c in data.get("clients") or []:
    if c.get("name") == name and c.get("ids"):
        print(c["ids"][0])
        break
PY
)"
fi

if [[ -z "$CLIENT_IP" ]]; then
  echo "Need --ip <magenta-tv-ip>. Find it via --list or the AdGuard query log while Joyn shows the error." >&2
  exit 1
fi

ACTION="$(python3 - "$WORK/clients.json" "$CLIENT_NAME" "$CLIENT_IP" "$WORK/payload.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
name, ip, out = sys.argv[2], sys.argv[3], sys.argv[4]
existing = None
for c in data.get("clients") or []:
    if c.get("name") == name or ip in (c.get("ids") or []):
        existing = c
        break

ids = list((existing or {}).get("ids") or [])
if ip not in ids:
    ids.append(ip)

client = {
    "name": existing.get("name", name) if existing else name,
    "ids": ids,
    "use_global_settings": False,
    "filtering_enabled": False,
    "parental_enabled": False,
    "safebrowsing_enabled": (existing or {}).get("safebrowsing_enabled", True),
    "safesearch_enabled": False,
    "use_global_blocked_services": True,
    "blocked_services": (existing or {}).get("blocked_services") or [],
    "upstreams": (existing or {}).get("upstreams") or [],
    "tags": (existing or {}).get("tags") or ["device_tv"],
    "ignore_querylog": False,
    "ignore_statistics": False,
}
if existing:
    with open(out, "w", encoding="utf-8") as f:
        json.dump({"name": existing["name"], "data": client}, f)
    print("update")
else:
    with open(out, "w", encoding="utf-8") as f:
        json.dump(client, f)
    print("add")
PY
)"

if [[ "$ACTION" == "update" ]]; then
  api POST /control/clients/update --data-binary @"$WORK/payload.json" >/dev/null
  echo "Updated client: filtering disabled for $CLIENT_NAME ($CLIENT_IP)"
else
  api POST /control/clients/add --data-binary @"$WORK/payload.json" >/dev/null
  echo "Added client: filtering disabled for $CLIENT_NAME ($CLIENT_IP)"
fi

echo "Next: reboot Magenta TV (or wait ~1 min), open Joyn again."
