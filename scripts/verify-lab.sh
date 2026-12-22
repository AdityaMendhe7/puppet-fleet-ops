#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Certificates must already be signed. The second run must be idempotent.
for agent in agent-debian agent-rocky; do
  for pass in 1 2; do
    echo "Running $agent, pass $pass"
    code=0
    docker compose exec -T "$agent" puppet agent --test --detailed-exitcodes \
      --server puppet --certname "$agent" --environment production --waitforcert 0 || code=$?
    if [[ "$pass" == 1 && ( "$code" == 0 || "$code" == 2 ) ]]; then
      :
    elif [[ "$pass" == 2 && "$code" == 0 ]]; then
      :
    else
      echo "Unexpected Puppet exit code $code on $agent pass $pass" >&2
      exit 1
    fi
  done
  docker compose exec -T "$agent" cat /etc/puppet-fleet-ops.txt
done
