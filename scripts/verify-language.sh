#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ruby tests/fact_test.rb
root=/etc/puppetlabs/code/environments/production
run_puppet() {
  docker compose exec -T puppet puppet apply --noop --detailed-exitcodes \
    --modulepath "$root/site-modules" "$root/$1"
}
run_puppet tests/language.pp
for fixture in invalid_name invalid_dns invalid_mode cycle; do
  log="$(mktemp)"
  code=0
  run_puppet "tests/fixtures/$fixture.pp" > "$log" 2>&1 || code=$?
  case "$fixture" in
    invalid_name|invalid_dns) pattern='Invalid nginx server name' ;;
    invalid_mode) pattern='expects a match for Fleet::File_mode|expects a value of type Fleet::File_mode' ;;
    cycle) pattern='dependency cycle|Dependency cycle' ;;
  esac
  if [[ "$code" == 0 || "$code" == 2 ]] || ! grep -Eq "$pattern" "$log"; then
    cat "$log" >&2
    rm -f "$log"
    echo "Unexpected result for $fixture (exit $code)" >&2
    exit 1
  fi
  rm -f "$log"
  echo "Expected failure verified: $fixture"
done
code=0
run_puppet tests/fixtures/cycle_fixed.pp || code=$?
if [[ "$code" != 0 && "$code" != 2 ]]; then
  echo "Fixed ordering failed (exit $code)" >&2
  exit 1
fi
echo "Acyclic ordering verified"
log="$(mktemp)"
code=0
run_puppet tests/config_relationships.pp > "$log" 2>&1 || code=$?
if [[ "$code" != 0 && "$code" != 2 ]] || ! grep -Fq 'Service[fleet-test-service]: Would have triggered' "$log"; then
  cat "$log" >&2
  rm -f "$log"
  echo "Configuration notification check failed" >&2
  exit 1
fi
rm -f "$log"
echo "Configuration notification verified in noop mode"
