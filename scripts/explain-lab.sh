#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
facts="$(mktemp)"
trap 'rm -f "$facts"' EXIT
docker compose exec -T agent-debian facter --json > "$facts"
# Supply the CLI's local trusted identity fields for a node-level lookup.
# This does not simulate a signed certificate extension.
python3 - "$facts" <<'PY'
import json
import sys
from pathlib import Path
path = Path(sys.argv[1])
facts = json.loads(path.read_text())
facts.update(hostname="agent-debian", domain="", fqdn="agent-debian", clientcert="agent-debian")
path.write_text(json.dumps(facts))
PY
docker compose cp "$facts" puppet:/tmp/fleet-lookup-facts.json
for key in profile::logrotate::retention profile::ssh_hardening::service_name profile::nginx::listen_port; do
  docker compose exec -T puppet puppet lookup "$key" --environment production \
    --node agent-debian --facts /tmp/fleet-lookup-facts.json --explain
done
