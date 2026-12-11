#!/usr/bin/env bash
#
# watchdog.sh — If 192.168.1.140 is not reachable, reboot 192.168.1.132.
#
# Designed to run on a Linux server (systemd timer/cron). Calls the existing
# reboot-wpa2220.sh to perform the actual reboot of the powerline extender.
#
# Environment / flags:
#   TARGET=192.168.1.140        host to monitor
#   ROUTER=192.168.1.132        host to reboot
#   ROUTER_USER=admin            router credentials
#   ROUTER_PASS=admin
#   CHECKS=3                    number of probe attempts before declaring down
#   INTERVAL=2                  seconds between probes
#   COOLDOWN=300                seconds to wait after a reboot before probing again
#   REBOOT_SCRIPT=/path/...     path to reboot-wpa2220.sh
#   LOG_FILE=/var/log/...       optional log file (defaults to stdout)
#   DRY_RUN=1                   print what would happen, do nothing

set -euo pipefail

TARGET="${TARGET:-192.168.1.140}"
ROUTER="${ROUTER:-192.168.1.132}"
ROUTER_USER="${ROUTER_USER:-admin}"
ROUTER_PASS="${ROUTER_PASS:-admin}"
CHECKS="${CHECKS:-3}"
INTERVAL="${INTERVAL:-2}"
COOLDOWN="${COOLDOWN:-300}"
REBOOT_SCRIPT="${REBOOT_SCRIPT:-$(dirname "$0")/reboot-wpa2220.sh}"
LOG_FILE="${LOG_FILE:-}"
DRY_RUN="${DRY_RUN:-0}"
STATE_DIR="${STATE_DIR:-/var/lib/reboot-watchdog}"
STATE_FILE="${STATE_DIR}/last_reboot"

log() {
  local line="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
  if [[ -n "$LOG_FILE" ]]; then
    echo "$line" >> "$LOG_FILE"
  fi
  echo "$line"
}

# --- cooldown: don't reboot again too soon ---
if [[ -f "$STATE_FILE" ]]; then
  last="$(cat "$STATE_FILE" 2>/dev/null || echo 0)"
  now="$(date +%s)"
  if (( now - last < COOLDOWN )); then
    log "Cooldown active (last reboot $((now-last))s ago < ${COOLDOWN}s). Skipping."
    exit 0
  fi
fi

# --- probe target reachability ---
reachable=0
for i in $(seq 1 "$CHECKS"); do
  if ping -c 1 -W 2 "$TARGET" >/dev/null 2>&1; then
    reachable=1
    break
  fi
  # fallback: TCP connect to common ports
  if command -v nc >/dev/null 2>&1; then
    for port in 80 443 22; do
      if nc -z -w2 "$TARGET" "$port" >/dev/null 2>&1; then
        reachable=1
        break 2
      fi
    done
  fi
  sleep "$INTERVAL"
done

if [[ "$reachable" == "1" ]]; then
  log "Target ${TARGET} is reachable. Nothing to do."
  exit 0
fi

log "Target ${TARGET} is NOT reachable after ${CHECKS} attempts."

if [[ "$DRY_RUN" == "1" ]]; then
  log "DRY_RUN=1: would reboot ${ROUTER}."
  exit 0
fi

log "Rebooting ${ROUTER}..."
if [[ ! -x "$REBOOT_SCRIPT" ]]; then
  log "ERROR: reboot script not executable: ${REBOOT_SCRIPT}" >&2
  exit 1
fi

HOST="$ROUTER" USER="$ROUTER_USER" PASS="$ROUTER_PASS" CONFIRM=0 \
  "$REBOOT_SCRIPT" || true

mkdir -p "$STATE_DIR"
date +%s > "$STATE_FILE"
log "Reboot issued for ${ROUTER}."
