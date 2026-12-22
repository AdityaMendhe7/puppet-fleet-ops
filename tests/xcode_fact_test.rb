# frozen_string_literal: true

require 'minitest/autorun'
require 'minitest/mock'
require 'open3'

# Capture the resolver without requiring a Puppet installation on the host.
module Facter
  class << self
    attr_accessor :resolver

    def add(_name, &block)
      instance_eval(&block)
    end

    def confine(**_conditions); end

    def setcode(&block)
      self.resolver = block
    end
  end
end

require_relative '../site-modules/fleet/lib/facter/fleet_xcode_cli_tools'

class XcodeCliToolsTest < Minitest::Test
  Status = Struct.new(:ok) do
    def success?
      ok
    end
  end

  def test_selected_developer_directory
    Open3.stub(:capture3, ['/Developer', '', Status.new(true)]) do
      File.stub(:directory?, true) { assert_equal true, Facter.resolver.call }
      File.stub(:directory?, false) { assert_equal false, Facter.resolver.call }
    end
  end

  def test_failed_or_missing_xcode_select
    Open3.stub(:capture3, ['', 'not selected', Status.new(false)]) do
      assert_equal false, Facter.resolver.call
    end
    Open3.stub(:capture3, ->(*) { raise Errno::ENOENT }) do
      assert_equal false, Facter.resolver.call
    end
  end
end
