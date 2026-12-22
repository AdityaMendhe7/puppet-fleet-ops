# frozen_string_literal: true

# Compile a synthetic Darwin catalog. This never applies resources.
require 'fileutils'
require 'json'
require 'rexml/document'
require 'yaml'
require 'puppet'
require 'puppet/node/facts'
require 'puppet/parser/compiler'
require 'puppet/context/trusted_information'

root, work, scenario = ARGV
abort 'usage: compile_darwin.rb ROOT WORK SCENARIO' unless root && work && scenario
env = File.join(work, 'environments', 'production')
FileUtils.mkdir_p(File.join(env, 'modules'))
FileUtils.cp(File.join(root, 'environment.conf'), env)
FileUtils.cp(File.join(root, 'hiera.yaml'), env)
FileUtils.cp_r(File.join(root, 'manifests'), env)
FileUtils.cp_r(File.join(root, 'data'), env)
FileUtils.rm_f(File.join(env, 'data', 'secrets.eyaml'))
FileUtils.ln_s(File.join(root, 'site-modules'), File.join(env, 'site-modules'))
FileUtils.ln_s(File.join(work, 'homebrew'), File.join(env, 'modules', 'homebrew'))
File.write(File.join(env, 'data', 'nodes', 'mac-build-test.yaml'), {
  'profile::macos_base::manage_packages' => true,
  'profile::macos_base::hosts' => { 'build-cache.fleet.example' => '192.0.2.10' },
  'profile::mac_build_agent::manage_preferences' => true,
  'profile::mac_build_agent::manage_heartbeat' => true,
  'profile::mac_build_agent::require_xcode_cli_tools' => true,
}.to_yaml) unless scenario == 'defaults'

Puppet.initialize_settings(['--environmentpath', File.join(work, 'environments'), '--environment', 'production'])
$LOAD_PATH.unshift(File.join(work, 'homebrew', 'lib'))
require 'puppet/provider/package/brew'
require 'puppet/provider/package/brewcask'

facts = Puppet::Node::Facts.new('mac-build-test', {
  'os' => { 'family' => 'Darwin', 'name' => 'Darwin', 'release' => { 'major' => '24' } },
  'kernel' => 'Darwin',
  'networking' => { 'hostname' => 'mac-build-test' },
  'fleet_service_manager' => 'launchd',
  'fleet_xcode_cli_tools' => scenario != 'missing_tools',
})
node = Puppet::Node.new('mac-build-test', environment: 'production')
node.fact_merge(facts)
trusted = Puppet::Context::TrustedInformation.new('remote', 'mac-build-test', { 'pp_role' => 'mac_build_agent' })

if scenario == 'missing_tools'
  begin
    Puppet.override(trusted_information: trusted) { Puppet::Parser::Compiler.compile(node) }
  rescue Puppet::Error => e
    abort "Unexpected failure: #{e.message}" unless e.message.include?('Xcode command line tools are required')
    puts 'Missing Xcode tools rejected'
    exit 0
  end
  abort 'Expected the Xcode guard to fail'
end

catalog = Puppet.override(trusted_information: trusted) { Puppet::Parser::Compiler.compile(node) }
if scenario == 'defaults'
  raise 'Heartbeat unexpectedly enabled' if catalog.resource('Service', 'com.example.puppet-fleet.build-heartbeat')
  raise 'Preferences unexpectedly enabled' if catalog.resource('Exec', 'fleet-xcode-parallel-jobs')
  puts 'Default opt-out catalog verified'
  exit 0
end
raise 'Missing brew formula' unless catalog.resource('Package', 'git')[:provider].to_s == 'brew'
raise 'Missing brew cask' unless catalog.resource('Package', 'visual-studio-code')[:provider].to_s == 'brewcask'
host = catalog.resource('Host', 'build-cache.fleet.example')
raise 'Missing host entry' unless host && host[:ip] == '192.0.2.10'
preference = catalog.resource('Exec', 'fleet-xcode-parallel-jobs')
raise 'Missing guarded preference' unless preference[:unless] && preference[:user] == 'buildagent'
label = 'com.example.puppet-fleet.build-heartbeat'
raise 'Missing launchd service' unless catalog.resource('Service', label)[:provider].to_s == 'launchd'
plist_file = catalog.resource('File', "/Library/LaunchDaemons/#{label}.plist")
raise 'Unsafe plist permissions' unless plist_file[:owner] == 'root' && plist_file[:group] == 'wheel' && plist_file[:mode] == '0644'
plist = plist_file[:content]
xml = REXML::Document.new(plist)
raise 'Invalid plist root' unless xml.root.name == 'plist'
raise 'Missing non-root service user' unless plist.include?('<string>buildagent</string>')
raise 'Missing keepalive' unless plist.include?('<key>KeepAlive</key>')
File.write(File.join(work, 'build-heartbeat.plist'), plist)
puts "Synthetic Darwin catalog compiled with #{catalog.resources.length} resources"
