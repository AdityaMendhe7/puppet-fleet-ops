#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=/etc/puppetlabs/code/environments/production
name="drill-$(date +%s)-$$"
ssl="/tmp/$name"
cleanup() {
  docker compose exec -T puppet puppetserver ca clean --certname "$name" >/dev/null 2>&1 || true
  docker compose exec -T agent-debian rm -rf "$ssl" || true
}
trap cleanup EXIT

# Create a unique unsigned request in the disposable lab.
code=0
docker compose exec -T agent-debian puppet agent --test --waitforcert 0 \
  --server puppet --certname "$name" --ssldir "$ssl" || code=$?
if [[ "$code" == 0 ]]; then
  echo 'Unsigned agent unexpectedly succeeded' >&2
  exit 1
fi
docker compose exec -T puppet test -f "/etc/puppetlabs/puppetserver/ca/requests/$name.pem"
docker compose exec -T puppet puppetserver ca list | grep -F "$name"
echo 'Unsigned certificate request verified'

for fixture in missing_lookup cycle; do
  log="$(mktemp)"
  code=0
  docker compose exec -T puppet puppet apply --noop --detailed-exitcodes \
    --modulepath "$root/site-modules" "$root/tests/fixtures/$fixture.pp" > "$log" 2>&1 || code=$?
  case "$fixture" in
    missing_lookup) pattern='expects a value for|not found|did not find a value' ;;
    cycle) pattern='dependency cycle|Dependency cycle' ;;
  esac
  if [[ "$code" == 0 || "$code" == 2 ]] || ! grep -Eq "$pattern" "$log"; then
    cat "$log" >&2
    rm -f "$log"
    echo "Unexpected result for $fixture" >&2
    exit 1
  fi
  rm -f "$log"
  echo "Expected failure verified: $fixture"
done

# Alter only the managed marker in the disposable Debian container.
docker compose exec -T agent-debian sh -c 'echo drift > /etc/puppet-fleet-ops.txt'
for pass in 1 2; do
  code=0
  docker compose exec -T agent-debian puppet agent --test --detailed-exitcodes \
    --server puppet --certname agent-debian --environment production --waitforcert 0 || code=$?
  expected=2
  if [[ "$pass" == 2 ]]; then expected=0; fi
  if [[ "$code" != "$expected" ]]; then
    echo "Drift pass $pass returned $code, expected $expected" >&2
    exit 1
  fi
  echo "Drift pass $pass exit $code"
done
actual="$(docker compose exec -T agent-debian cat /etc/puppet-fleet-ops.txt)"
[[ "$actual" == 'Managed by puppet-fleet-ops on agent-debian' ]]
echo 'Drift correction verified'
