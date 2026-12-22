#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Only for a fresh, disposable Compose lab with the checked-in CSR requests.
ready=false
for attempt in $(seq 1 90); do
  if curl -skf --max-time 3 -o /dev/null https://127.0.0.1:8140/status/v1/simple; then
    ready=true
    break
  fi
  sleep 2
done
if [[ "$ready" != true ]]; then
  echo 'Puppet Server did not become ready' >&2
  docker compose logs --tail=80 puppet
  exit 1
fi

for entry in agent-debian:web_server agent-rocky:linux_base; do
  agent="${entry%%:*}"
  role="${entry#*:}"
  request="/etc/puppetlabs/puppetserver/ca/requests/$agent.pem"
  if docker compose exec -T "$agent" puppet agent --test --waitforcert 0 \
    --server puppet --certname "$agent"; then
    echo "Expected an unsigned request for $agent in a fresh lab" >&2
    exit 1
  fi
  docker compose exec -T puppet test -f "$request"
  csr="$(docker compose exec -T puppet openssl req -in "$request" -noout -text)"
  if ! grep -q "$role" <<< "$csr"; then
    echo "Requested role missing for $agent" >&2
    exit 1
  fi
  docker compose exec -T puppet puppetserver ca sign --certname "$agent"
done

bash scripts/verify-lab.sh
