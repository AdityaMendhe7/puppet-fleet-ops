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
  case "$agent" in
    agent-debian) expected="Managed by puppet-fleet-ops on agent-debian"; retention=5 ;;
    agent-rocky) expected="Managed by puppet-fleet-ops on agent-rocky"; retention=14 ;;
  esac
  actual="$(docker compose exec -T "$agent" cat /etc/puppet-fleet-ops.txt)"
  if [[ "$actual" != "$expected" ]]; then
    echo "Unexpected managed file content on $agent" >&2
    exit 1
  fi
  docker compose exec -T "$agent" grep -q "rotate $retention" /etc/logrotate.d/fleet
  manager="$(docker compose exec -T "$agent" cat /etc/puppet-fleet-service-manager)"
  if [[ "$manager" != "unavailable" ]]; then
    echo "Unexpected lab service manager: $manager" >&2
    exit 1
  fi
  echo "$actual"
done

docker compose exec -T agent-debian test -f /etc/nginx/conf.d/fleet.conf
docker compose exec -T agent-rocky test ! -f /etc/nginx/conf.d/fleet.conf
echo "Role-specific nginx configuration verified"
docker compose exec -T agent-debian grep -q 'server_name web.fleet.example' /etc/nginx/conf.d/fleet.conf
echo "Node and role Hiera values verified"
docker compose exec -T agent-debian getent passwd fleet_demo
docker compose exec -T agent-debian grep -q 'fleet_demo ALL=(root) /usr/bin/true' /etc/sudoers.d/fleet-fleet_demo
echo "Managed lab account and sudo rule verified"
