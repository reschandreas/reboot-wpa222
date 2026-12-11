# reboot-wpa2220

A small, self-contained watchdog for Linux servers: if a monitored host
(`192.0.2.140` by default) becomes unreachable, it reboots a TP-Link
TL-WPA2220 powerline extender (`192.0.2.132` by default) via its web
interface, so the downstream network comes back on its own.

Originally built for a home/office setup where the powerline extender
occasionally hangs and takes the monitored server with it.

## How it works

1. `watchdog.sh` probes the monitored host (ping + TCP fallback to ports
   80/443/22, several retries).
2. If it is unreachable, it invokes `reboot-wpa2220.sh`, which sends the
   reboot request to the extender's `SysRebootRpm` endpoint.
3. A cooldown prevents reboot loops. State is stored under
   `/var/lib/reboot-wpa2220`.

A systemd timer runs the watchdog once a minute (and 60s after boot).

## Requirements

- Linux with systemd
- `curl`, `ping`, and (optionally) `nc`
- Network reachability to the extender and the monitored host
- The extender's web UI credentials (default `admin` / `admin`)

## Install

```bash
git clone https://github.com/reschandreas/reboot-wpa2220.git
cd reboot-wpa2220
sudo ./install.sh
```

`install.sh` copies the scripts to `/opt/reboot-wpa2220`, installs the
systemd units, and enables the timer.

## Configuration

> **Note:** The default IP addresses are `192.0.2.x` (RFC 5737 TEST-NET
> documentation ranges) so the repository ships no real addresses. Override
> `TARGET` and `ROUTER` (and credentials) with your actual values.

All options are environment variables (also set in the systemd unit):

| Variable | Default | Meaning |
|---|---|---|
| `TARGET` | `192.0.2.140` | Host to monitor |
| `ROUTER` | `192.0.2.132` | Host to reboot |
| `ROUTER_USER` | `admin` | Extender web UI user |
| `ROUTER_PASS` | `admin` | Extender web UI password |
| `CHECKS` | `3` | Probe attempts before declaring down |
| `INTERVAL` | `2` | Seconds between probes |
| `COOLDOWN` | `300` | Seconds to wait after a reboot |
| `REBOOT_SCRIPT` | auto | Path to `reboot-wpa2220.sh` |
| `STATE_DIR` | `/var/lib/reboot-wpa2220` | Where cooldown state is stored |
| `LOG_FILE` | (stdout/journal) | Optional log file |
| `DRY_RUN` | `0` | `1` = print actions, do nothing |

Manual run:

```bash
DRY_RUN=1 sudo /opt/reboot-wpa2220/watchdog.sh
```

## Uninstall

```bash
sudo systemctl disable --now reboot-wpa2220.timer
sudo rm -rf /opt/reboot-wpa2220 /var/lib/reboot-wpa2220
sudo rm /etc/systemd/system/reboot-wpa2220.{service,timer}
sudo systemctl daemon-reload
```

## Security notes

- Credentials are stored in the systemd unit file (mode 0644 by default).
  If your extender uses non-default credentials, consider restricting the
  unit file permissions or using a credentials file sourced by the service.
- The reboot endpoint is unauthenticated beyond HTTP Basic auth; only run
  this on a trusted network.

## License

MIT — see [LICENSE](LICENSE).

## Contributing

Issues and pull requests welcome. Please run `shellcheck` on any shell
changes before submitting.
