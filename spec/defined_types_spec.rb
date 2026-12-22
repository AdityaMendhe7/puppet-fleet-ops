# frozen_string_literal: true

RSpec.describe 'fleet::app_config', type: :define do
  let(:facts) { LINUX_FACTS.values.first }
  let(:title) { '/tmp/fleet-example.conf' }
  let(:pre_condition) { "service { 'fleet-test': }" }
  let(:params) { { 'content' => 'example', 'mode' => '0640', 'service_name' => 'fleet-test' } }

  it { is_expected.to compile.with_all_deps }
  it do
    is_expected.to contain_file('/tmp/fleet-example.conf')
      .with_mode('0640').that_notifies('Service[fleet-test]')
  end
end
