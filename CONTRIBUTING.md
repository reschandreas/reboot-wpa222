# Contributing

Thanks for your interest! This is a small project; contributions are welcome.

## Guidelines

- Keep scripts POSIX-ish bash (`#!/usr/bin/env bash`, `set -euo pipefail`).
- Run `shellcheck` locally before submitting: `shellcheck -s bash *.sh`.
- Test changes with `DRY_RUN=1` so you don't actually reboot hardware.
- Don't commit real credentials; use the environment variables.

## Reporting issues

Please include: extender model/firmware, monitored host type, OS, and the
relevant journalctl output.
