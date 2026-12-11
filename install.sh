#!/usr/bin/env bash
# install.sh — install reboot-wpa2220 on a Linux server (systemd).
set -euo pipefail

INSTALL_DIR="/opt/reboot-wpa2220"
STATE_DIR="/var/lib/reboot-wpa2220"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR" "$STATE_DIR"
install -m 0755 "$SCRIPT_DIR/reboot-wpa2220.sh" "$INSTALL_DIR/reboot-wpa2220.sh"
install -m 0755 "$SCRIPT_DIR/watchdog.sh" "$INSTALL_DIR/watchdog.sh"
install -m 0644 "$SCRIPT_DIR/reboot-wpa2220.service" /etc/systemd/system/reboot-wpa2220.service
install -m 0644 "$SCRIPT_DIR/reboot-wpa2220.timer" /etc/systemd/system/reboot-wpa2220.timer

systemctl daemon-reload
systemctl enable --now reboot-wpa2220.timer
echo "Installed. Timer status:"
systemctl status reboot-wpa2220.timer --no-pager || true
echo
echo "Test manually:  DRY_RUN=1 $INSTALL_DIR/watchdog.sh"
echo "Logs:           journalctl -u reboot-wpa2220.service -f"
