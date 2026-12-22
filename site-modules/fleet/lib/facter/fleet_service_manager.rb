# frozen_string_literal: true

# Report the local service manager for diagnostics and Linux service guards.
Facter.add(:fleet_service_manager) do
  setcode do
    case Facter.value(:kernel)
    when 'Darwin'
      'launchd'
    when 'Linux'
      File.directory?('/run/systemd/system') ? 'systemd' : 'unavailable'
    else
      'unknown'
    end
  end
end
