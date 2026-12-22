# frozen_string_literal: true

RSpec.describe 'profile::sudo', type: :class do
  let(:facts) { LINUX_FACTS.values.first.merge('fleet_service_manager' => 'systemd') }
  let(:pre_condition) do
    "class { 'profile::base': manage_packages => false, manage_services => false, packages => [] }"
  end
  let(:params) { { 'rules' => { 'fleet_demo' => '/usr/bin/true' } } }

  it { is_expected.to compile.with_all_deps }
  it do
    is_expected.to contain_file('/etc/sudoers.d/fleet-fleet_demo')
      .with_mode('0440')
      .with_content("fleet_demo ALL=(root) /usr/bin/true\n")
  end
end

RSpec.describe 'profile::mac_build_agent', type: :class do
  let(:facts) { DARWIN_FACTS.values.first.merge('fleet_xcode_cli_tools' => true) }
  let(:params) do
    {
      'manage_heartbeat' => true,
      'manage_preferences' => true,
      'require_xcode_cli_tools' => true,
    }
  end

  it { is_expected.to compile.with_all_deps }
  it do
    is_expected.to contain_file('/Library/LaunchDaemons/com.example.puppet-fleet.build-heartbeat.plist')
      .with_owner('root').with_group('wheel').with_mode('0644')
      .with_content(%r{<key>UserName</key>\s*<string>buildagent</string>})
  end
  it do
    is_expected.to contain_service('com.example.puppet-fleet.build-heartbeat')
      .with_provider('launchd').with_ensure('running')
  end
  it { is_expected.to contain_exec('fleet-xcode-parallel-jobs').with_user('buildagent').with_unless(%r{defaults read}) }
end
