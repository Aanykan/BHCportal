#!/usr/bin/env bash
# Merges Joyn allowlist rules into AdGuard Home custom filtering rules.
# Requires: curl, python3
#
# Usage:
#   export AGH_URL="https://adguard.velko-design.de"
#   export AGH_USER="admin"
#   export AGH_PASS="..."
#   ./scripts/apply-joyn-allowlist.sh
#
# Optional:
#   AGH_MODE=allowlist   # add as DNS allowlist URL instead of custom rules (default: merge)
#   AGH_ALLOWLIST_URL=   # raw URL for allowlist mode (defaults to GitHub raw on this branch)

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ALLOWLIST_FILE="${ALLOWLIST_FILE:-$ROOT/streaming-allowlist.txt}"
AGH_URL="${AGH_URL:-https://adguard.velko-design.de}"
AGH_USER="${AGH_USER:-}"
AGH_PASS="${AGH_PASS:-}"
AGH_MODE="${AGH_MODE:-merge}"
AGH_ALLOWLIST_URL="${AGH_ALLOWLIST_URL:-https://raw.githubusercontent.com/Aanykan/BHCportal/cursor/joyn-adguard-allowlist-b1de/adguard/streaming-allowlist.txt}"
MARKER_BEGIN="! --- BEGIN streaming-allowlist (managed) ---"
MARKER_END="! --- END streaming-allowlist (managed) ---"

if [[ -z "$AGH_USER" || -z "$AGH_PASS" ]]; then
  echo "Set AGH_USER and AGH_PASS (AdGuard Home login)." >&2
  exit 1
fi

if [[ ! -f "$ALLOWLIST_FILE" ]]; then
  echo "Allowlist not found: $ALLOWLIST_FILE" >&2
  exit 1
fi

COOKIE_JAR="$(mktemp)"
WORK="$(mktemp -d)"
trap 'rm -rf "$COOKIE_JAR" "$WORK"' EXIT

login() {
  local code
  code="$(
    AGH_USER="$AGH_USER" AGH_PASS="$AGH_PASS" curl -sS -o "$WORK/login.json" -w '%{http_code}' \
      -c "$COOKIE_JAR" -b "$COOKIE_JAR" \
      -H 'Content-Type: application/json' \
      -X POST "$AGH_URL/control/login" \
      -d "$(python3 -c 'import json,os; print(json.dumps({"name":os.environ["AGH_USER"],"password":os.environ["AGH_PASS"]}))')"
  )"
  if [[ "$code" != "200" ]]; then
    echo "Login failed (HTTP $code). Check AGH_URL / credentials." >&2
    cat "$WORK/login.json" 2>/dev/null || true
    exit 1
  fi
}

api() {
  local method="$1" path="$2"
  shift 2
  curl -sS -c "$COOKIE_JAR" -b "$COOKIE_JAR" \
    -H 'Content-Type: application/json' \
    -X "$method" "$AGH_URL$path" "$@"
}

login

if [[ "$AGH_MODE" == "allowlist" ]]; then
  echo "Adding DNS allowlist: $AGH_ALLOWLIST_URL"
  payload="$(AGH_ALLOWLIST_URL="$AGH_ALLOWLIST_URL" python3 -c 'import json,os; print(json.dumps({"name":"Joyn Allowlist (BHCportal)","url":os.environ["AGH_ALLOWLIST_URL"],"whitelist":True}))')"
  api POST /control/filtering/add_url -d "$payload" | tee "$WORK/add.json" || true
  api POST /control/filtering/refresh -d '{"whitelist":true}' >/dev/null || true
  echo "Done. Refresh filters in the UI if needed."
  exit 0
fi

echo "Merging Joyn rules into custom filtering rules..."
api GET /control/filtering/status > "$WORK/status.json"
cp "$ALLOWLIST_FILE" "$WORK/joyn.txt"

python3 - "$WORK/status.json" "$WORK/joyn.txt" "$MARKER_BEGIN" "$MARKER_END" "$WORK/set-rules.json" <<'PY'
import json, sys

status_path, joyn_path, begin, end, out_path = sys.argv[1:6]
with open(status_path, encoding="utf-8") as f:
    status = json.load(f)
with open(joyn_path, encoding="utf-8") as f:
    joyn_block = [line.rstrip("\n") for line in f if line.strip()]

existing = status.get("user_rules") or []
out = []
skip = False
for line in existing:
    if line.strip() == begin:
        skip = True
        continue
    if line.strip() == end:
        skip = False
        continue
    if not skip:
        out.append(line)

joyn_set = {l for l in joyn_block if l.strip() and not l.lstrip().startswith("!")}
out = [l for l in out if l not in joyn_set]
out.append(begin)
out.extend(joyn_block)
out.append(end)

with open(out_path, "w", encoding="utf-8") as f:
    json.dump({"rules": out}, f, ensure_ascii=False)
print(f"Prepared {len(out)} custom rules ({len(joyn_block)} Joyn lines).")
PY

api POST /control/filtering/set_rules --data-binary @"$WORK/set-rules.json" >/dev/null
echo "Custom rules updated (existing non-Joyn rules kept)."
