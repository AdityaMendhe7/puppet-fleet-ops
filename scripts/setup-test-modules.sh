#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
archive="$(mktemp)"
trap 'rm -f "$archive"' EXIT
curl -fsSL --max-time 120 https://forgeapi.puppet.com/v3/files/thekevjames-homebrew-2.1.1.tar.gz -o "$archive"
expected=dbdeeae660e7a61aa19394c4797f1bcdd46af1d3a98980773c7fdbdf352f4f82
actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
[[ "$actual" == "$expected" ]] || { echo 'Homebrew module checksum mismatch' >&2; exit 1; }
mkdir -p vendor/puppet-modules/homebrew
tar -xzf "$archive" --strip-components=1 -C vendor/puppet-modules/homebrew
echo 'Pinned Homebrew provider ready'
