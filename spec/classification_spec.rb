# frozen_string_literal: true

RSpec.describe 'role::web_server', type: :class do
  let(:facts) { LINUX_FACTS.values.first.merge('fleet_service_manager' => 'systemd') }
  let(:pre_condition) { File.read(File.join(ROOT, 'manifests/site.pp')) }

  context 'with a signed web role' do
    let(:trusted_facts) { { 'pp_role' => 'web_server' } }

    it { is_expected.to compile.with_all_deps }
    it { is_expected.to contain_class('role::web_server') }
  end

  context 'with an unknown signed role' do
    let(:trusted_facts) { { 'pp_role' => 'unknown_role' } }

    it { is_expected.to compile.and_raise_error(/Unsupported fleet role/) }
  end
end

RSpec.describe 'profile::mac_build_agent', type: :class do
  let(:facts) { DARWIN_TEST_FACTS.values.first.merge('fleet_xcode_cli_tools' => false) }
  let(:params) { { 'require_xcode_cli_tools' => true } }

  it { is_expected.to compile.and_raise_error(/Xcode command line tools are required/) }
end
