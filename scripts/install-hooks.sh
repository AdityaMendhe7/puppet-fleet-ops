#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
existing="$(git config --local --get core.hooksPath || true)"
if [[ -n "$existing" && "$existing" != ".githooks" ]]; then
  echo "Existing core.hooksPath is $existing. Review it before changing hooks." >&2
  exit 1
fi
git config --local core.hooksPath .githooks
echo 'Installed repository pre-commit hook'
