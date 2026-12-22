# Manage common Linux files and guard service management.
class profile::base (
  Boolean $manage_packages,
  Boolean $manage_services,
  Array[String[1]] $packages,
  Sensitive[String] $example_token = Sensitive(''),
) {
  if $facts['kernel'] != 'Linux' {
    fail('profile::base requires Linux')
  }

  if $manage_services and $facts['fleet_service_manager'] != 'systemd' {
    fail('Linux service management requires the systemd service manager')
  }

  file { '/etc/puppet-fleet-service-manager':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "${facts['fleet_service_manager']}\n",
  }

  if $manage_packages {
    package { $packages:
      ensure => installed,
    }
  }

  file { '/etc/puppet-fleet-ops.txt':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "Managed by puppet-fleet-ops on ${facts['networking']['hostname']}\n",
  }
}
