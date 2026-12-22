#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo 'Validating Puppet syntax'
find manifests site-modules tests -name '*.pp' -print0 | xargs -0 bundle exec puppet parser validate
find site-modules -name '*.epp' -print0 | while IFS= read -r -d '' template; do
  bundle exec puppet epp validate "$template"
done

echo 'Linting Puppet and Ruby'
find manifests site-modules -name '*.pp' -print0 | xargs -0 bundle exec puppet-lint --fail-on-warnings --with-filename
bundle exec rubocop

echo 'Checking shell and Puppetfile syntax'
for script in scripts/*.sh lab/server/start.sh; do bash -n "$script"; done
bash -n .githooks/pre-commit
sh -n site-modules/profile/files/build-heartbeat.sh
ruby -c Puppetfile

echo 'Running fact unit tests'
bundle exec ruby tests/fact_test.rb
bundle exec ruby tests/xcode_fact_test.rb

echo 'Running rspec-puppet'
bundle exec rspec
