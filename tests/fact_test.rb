# frozen_string_literal: true

# Exercise the fact's resolver without changing the host's service manager.
require 'minitest/autorun'
require 'minitest/mock'

module Facter
  class << self
    attr_accessor :kernel, :resolver

    def add(_name, &block)
      instance_eval(&block)
    end

    def setcode(&block)
      self.resolver = block
    end

    def value(_name)
      kernel
    end
  end
end

require_relative '../site-modules/fleet/lib/facter/fleet_service_manager'

class FleetServiceManagerTest < Minitest::Test
  def test_linux_with_and_without_systemd
    Facter.kernel = 'Linux'
    File.stub(:directory?, true) { assert_equal 'systemd', Facter.resolver.call }
    File.stub(:directory?, false) { assert_equal 'unavailable', Facter.resolver.call }
  end

  def test_darwin_and_unknown_kernel
    Facter.kernel = 'Darwin'
    assert_equal 'launchd', Facter.resolver.call
    Facter.kernel = 'Other'
    assert_equal 'unknown', Facter.resolver.call
  end
end
