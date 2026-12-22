# frozen_string_literal: true

require 'puppet'
require 'rspec-puppet'
require 'rspec-puppet-facts'

include RspecPuppetFacts

ROOT = File.expand_path('..', __dir__)
HOMEBREW_LIB = File.join(ROOT, 'vendor/puppet-modules/homebrew/lib')
abort 'Run scripts/setup-test-modules.sh first' unless File.directory?(HOMEBREW_LIB)
$LOAD_PATH.unshift(HOMEBREW_LIB)
require 'puppet/provider/package/brew'
require 'puppet/provider/package/brewcask'

RSpec.configure do |config|
  config.module_path = [File.join(ROOT, 'site-modules'), File.join(ROOT, 'vendor/puppet-modules')].join(File::PATH_SEPARATOR)
  config.hiera_config = File.join(ROOT, 'spec/hiera.yaml')
  config.stringify_facts = false
  config.facterdb_string_keys = true
  config.setup_fixtures = false
end

LINUX_FACTS = on_supported_os(
  facterversion: '4.10',
  supported_os: [
    { 'operatingsystem' => 'Debian', 'operatingsystemrelease' => ['12'] },
    { 'operatingsystem' => 'Rocky', 'operatingsystemrelease' => ['9'] },
  ],
)
DARWIN_FACTS = on_supported_os(
  facterversion: '4.2',
  supported_os: [{ 'operatingsystem' => 'Darwin', 'operatingsystemrelease' => ['20'] }],
)
raise 'Missing Linux fact snapshots' unless LINUX_FACTS.size == 2
raise 'Missing Darwin fact snapshot' unless DARWIN_FACTS.size == 1

# Supplement the older FacterDB Darwin snapshot with an Apple Silicon scenario.
darwin = DARWIN_FACTS.values.first
DARWIN_TEST_FACTS = DARWIN_FACTS.merge(
  'darwin-24-arm64-synthetic' => darwin.merge(
    'architecture' => 'arm64',
    'hardwaremodel' => 'arm64',
    'kernelrelease' => '24.6.0',
    'os' => darwin.fetch('os').merge(
      'architecture' => 'arm64',
      'hardware' => 'arm64',
      'release' => { 'full' => '24.6.0', 'major' => '24', 'minor' => '6' },
      'macosx' => { 'product' => 'macOS', 'version' => { 'full' => '15.6', 'major' => '15' } },
    ),
  ),
)
