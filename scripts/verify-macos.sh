#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
archive="$(mktemp)"
plist="$(mktemp)"
work=''
cleanup() {
  rm -f "$archive" "$plist"
  if [[ "$work" == /tmp/fleet-macos.* ]]; then
    docker compose exec -T puppet rm -rf "$work"
  fi
}
trap cleanup EXIT

# The provider is loaded only in a disposable container directory.
curl -fsSL --max-time 120 https://forgeapi.puppet.com/v3/files/thekevjames-homebrew-2.1.1.tar.gz -o "$archive"
expected=dbdeeae660e7a61aa19394c4797f1bcdd46af1d3a98980773c7fdbdf352f4f82
actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
[[ "$actual" == "$expected" ]] || { echo 'Homebrew module checksum mismatch' >&2; exit 1; }
work="$(docker compose exec -T puppet mktemp -d /tmp/fleet-macos.XXXXXX | tr -d '\r')"
[[ "$work" == /tmp/fleet-macos.* ]] || { echo 'Unexpected temporary path' >&2; exit 1; }
docker compose cp "$archive" "puppet:$work/homebrew.tar.gz"
docker compose exec -T puppet mkdir "$work/homebrew"
docker compose exec -T puppet tar -xzf "$work/homebrew.tar.gz" --strip-components=1 -C "$work/homebrew"
root=/etc/puppetlabs/code/environments/production
ruby=/opt/puppetlabs/puppet/bin/ruby
docker compose exec -T puppet "$ruby" "$root/tests/compile_darwin.rb" "$root" "$work" enabled
docker compose cp "puppet:$work/build-heartbeat.plist" "$plist"
python3 - "$plist" <<'PYPLIST'
import plistlib
import sys
with open(sys.argv[1], "rb") as stream:
    job = plistlib.load(stream)
assert job["Label"] == "com.example.puppet-fleet.build-heartbeat"
assert job["UserName"] == "buildagent"
assert job["KeepAlive"] is True and job["RunAtLoad"] is True
assert job["ProgramArguments"][0] == "/bin/sh"
print("Launchd plist structure verified")
PYPLIST
if command -v plutil >/dev/null; then
  plutil -lint -- "$plist"
fi
ruby tests/xcode_fact_test.rb
# A separate work directory avoids cached environment data between scenarios.
docker compose exec -T puppet mkdir "$work/missing"
docker compose exec -T puppet ln -s "$work/homebrew" "$work/missing/homebrew"
docker compose exec -T puppet "$ruby" "$root/tests/compile_darwin.rb" "$root" "$work/missing" missing_tools

docker compose exec -T puppet mkdir "$work/defaults"
docker compose exec -T puppet ln -s "$work/homebrew" "$work/defaults/homebrew"
docker compose exec -T puppet "$ruby" "$root/tests/compile_darwin.rb" "$root" "$work/defaults" defaults
