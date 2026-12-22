#!/bin/sh
# Publish a timestamp for the build-agent health check.
set -eu
umask 077
state='/Library/Application Support/PuppetFleetOps/state'
while :; do
  /bin/date -u '+%Y-%m-%dT%H:%M:%SZ' > "${state}/heartbeat.tmp"
  /bin/mv -f "${state}/heartbeat.tmp" "${state}/heartbeat"
  /bin/sleep 60
done
