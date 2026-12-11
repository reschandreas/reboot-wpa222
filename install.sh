#!/usr/bin/env bash
# install.sh — install the reboot watchdog on a Linux server (systemd).
set -euo pipefail

INSTALL_DIR="/opt/reboot-watchdog"
STATE_DIR="/var/lib/reboot-watchdog"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR" "$STATE_DIR"
install -m 0755 "$SCRIPT_DIR/reboot-wpa2220.sh" "$INSTALL_DIR/reboot-wpa2220.sh"
install -m 0755 "$SCRIPT_DIR/watchdog.sh" "$INSTALL_DIR/watchdog.sh"
install -m 0644 "$SCRIPT_DIR/reboot-watchdog.service" /etc/systemd/system/reboot-watchdog.service
install -m 0644 "$SCRIPT_DIR/reboot-watchdog.timer" /etc/systemd/system/reboot-watchdog.timer

systemctl daemon-reload
systemctl enable --now reboot-watchdog.timer
echo "Installed. Timer status:"
systemctl status reboot-watchdog.timer --no-pager || true
echo
echo "Test manually:  DRY_RUN=1 $INSTALL_DIR/watchdog.sh"
echo "Logs:           journalctl -u reboot-watchdog.service -f"
