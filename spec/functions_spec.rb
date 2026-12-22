# frozen_string_literal: true

RSpec.describe 'fleet::server_name', type: :puppet_function do
  it 'normalizes DNS names' do
    expect(subject.execute('Web.Fleet.Example')).to eq('web.fleet.example')
  end

  it 'allows the nginx default name' do
    expect(subject.execute('_')).to eq('_')
  end

  it 'rejects configuration injection' do
    expect { subject.execute('example.com; injected') }.to raise_error(Puppet::Error, /Invalid nginx server name/)
  end
end
