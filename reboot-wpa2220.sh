#!/usr/bin/env bash
#
# reboot-wpa2220.sh — Reboot the TP-Link TL-WPA2220 powerline extender
# at http://192.0.2.132/ (and compatible TP-Link "SysRebootRpm" firmware).
#
# Usage:
#   ./reboot-wpa2220.sh                 # reboot 192.0.2.132 with admin/admin
#   ./reboot-wpa2220.sh -u myuser -p mypass
#   HOST=192.168.1.50 USER=admin PASS=secret ./reboot-wpa2220.sh
#
# Requires: curl

set -euo pipefail

HOST="${HOST:-192.0.2.132}"
USER="${USER:-admin}"
PASS="${PASS:-admin}"
PORT="${PORT:-80}"
SCHEME="${SCHEME:-http}"
CONFIRM="${CONFIRM:-1}"   # set CONFIRM=0 to skip the yes/no prompt
TIMEOUT="${TIMEOUT:-15}"

while getopts "h:u:p:P:s:y" opt; do
  case "$opt" in
    h) HOST="$OPTARG" ;;
    u) USER="$OPTARG" ;;
    p) PASS="$OPTARG" ;;
    P) PORT="$OPTARG" ;;
    s) SCHEME="$OPTARG" ;;
    y) CONFIRM=0 ;;
    *) echo "Usage: $0 [-h host] [-u user] [-p pass] [-P port] [-s scheme] [-y]" >&2; exit 2 ;;
  esac
done

BASE="${SCHEME}://${HOST}:${PORT}"
REBOOT_URL="${BASE}/userRpm/SysRebootRpm.htm?Reboot=Reboot"

echo "Target : ${BASE}"
echo "User   : ${USER}"

# --- sanity check: device reachable & credentials valid ---
echo "Checking device reachability..."
http_status="$(curl -sS --max-time "$TIMEOUT" -o /dev/null -w "%{http_code}" \
        -u "${USER}:${PASS}" "${BASE}/" || true)"
if ! grep -qE '^(200|301|302)$' <<< "$http_status"; then
  echo "ERROR: device not reachable or credentials rejected (${BASE}/)" >&2
  exit 1
fi
echo "Device reachable, credentials accepted."

if [[ "$CONFIRM" == "1" ]]; then
  read -r -p "Reboot ${HOST}? [y/N] " ans
  case "${ans,,}" in
    y|yes) ;;
    *) echo "Aborted."; exit 0 ;;
  esac
fi

echo "Sending reboot request..."
# TP-Link SysRebootRpm expects a GET with Reboot=Reboot; the device reboots
# immediately and drops the connection, so a dropped/empty reply is normal.
http_code="$(curl -sS --max-time "$TIMEOUT" -o /dev/null -w "%{http_code}" \
  -u "${USER}:${PASS}" "$REBOOT_URL" 2>/dev/null || true)"
echo "HTTP status from reboot request: ${http_code:-<no response / connection dropped>}"

echo "Waiting for device to come back..."
for i in $(seq 1 60); do
  http_status="$(curl -sS --max-time 3 -o /dev/null -w "%{http_code}" \
        -u "${USER}:${PASS}" "${BASE}/" 2>/dev/null || true)"
  if grep -qE '^(200|301|302)$' <<< "$http_status"; then
    echo "Device is back online after ${i} attempt(s)."
    exit 0
  fi
  sleep 2
done

echo "WARNING: device did not respond within the wait window." >&2
exit 1
