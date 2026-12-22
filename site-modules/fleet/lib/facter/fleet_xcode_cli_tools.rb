# frozen_string_literal: true

# Detect a selected developer directory on macOS without installing anything.
require 'open3'

Facter.add(:fleet_xcode_cli_tools) do
  confine kernel: 'Darwin'
  setcode do
    begin
      output, _error, status = Open3.capture3('/usr/bin/xcode-select', '-p')
      status.success? && File.directory?(output.strip)
    rescue Errno::ENOENT
      false
    end
  end
end
