# frozen_string_literal: true

LINUX_FACTS.each do |os, os_facts|
  %w[linux_base web_server].each do |role|
    RSpec.describe "role::#{role}", type: :class do
      context "on #{os}" do
        let(:facts) { os_facts.merge('fleet_service_manager' => 'systemd') }
        let(:trusted_facts) { { 'pp_role' => role } }

        it { is_expected.to compile.with_all_deps }

        it 'manages the SSH hardening configuration' do
          is_expected.to contain_file('/etc/ssh/sshd_config.d/50-fleet.conf')
            .with_content(%r{PermitRootLogin no})
        end

        if role == 'web_server'
          it 'manages nginx using the role data' do
            is_expected.to contain_file('/etc/nginx/conf.d/fleet.conf')
              .with_content(%r{server_name web.fleet.example})
          end
        end
      end
    end
  end
end

DARWIN_TEST_FACTS.each do |os, os_facts|
  RSpec.describe 'role::mac_build_agent', type: :class do
    context "on #{os}" do
      let(:facts) { os_facts.merge('fleet_service_manager' => 'launchd', 'fleet_xcode_cli_tools' => true) }
      let(:trusted_facts) { { 'pp_role' => 'mac_build_agent' } }

      it { is_expected.to compile.with_all_deps }

      it 'declares formulae and casks from role data' do
        is_expected.to contain_package('git').with_provider('brew')
        is_expected.to contain_package('visual-studio-code').with_provider('brewcask')
      end

      it 'leaves the heartbeat opt-in' do
        is_expected.not_to contain_service('com.example.puppet-fleet.build-heartbeat')
      end
    end
  end
end

DARWIN_TEST_FACTS.each do |os, os_facts|
  %w[linux_base web_server].each do |role|
    RSpec.describe "role::#{role}", type: :class do
      context "on unsupported #{os}" do
        let(:facts) { os_facts }
        let(:trusted_facts) { { 'pp_role' => role } }

        it { is_expected.to compile.and_raise_error(/requires Linux/) }
      end
    end
  end
end

LINUX_FACTS.each do |os, os_facts|
  RSpec.describe 'role::mac_build_agent', type: :class do
    context "on unsupported #{os}" do
      let(:facts) { os_facts }
      let(:trusted_facts) { { 'pp_role' => 'mac_build_agent' } }

      it { is_expected.to compile.and_raise_error(/requires Darwin/) }
    end
  end
end
