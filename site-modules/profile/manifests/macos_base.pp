# Manage macOS packages, host entries and SSH client settings.
class profile::macos_base (
  Boolean $manage_packages,
  Array[Pattern[/\A[a-z0-9][a-z0-9@+_.-]*\z/]] $formulae,
  Array[Pattern[/\A[a-z0-9][a-z0-9@+_.-]*\z/]] $casks,
  Hash[String[1], String[1]] $hosts,
) {
  if $facts['os']['family'] != 'Darwin' {
    fail('profile::macos_base requires Darwin')
  }

  $overlap = $formulae.filter |String $name| { $name in $casks }
  if $overlap != [] {
    fail('Homebrew formulae and casks must have distinct package names')
  }
  if $manage_packages {
    package { $formulae:
      ensure   => installed,
      provider => brew,
    }
    package { $casks:
      ensure   => installed,
      provider => brewcask,
    }
  }

  $hosts.each |String $hostname, String $address| {
    host { $hostname:
      ensure => present,
      ip     => $address,
    }
  }

  file { '/etc/ssh/ssh_config.d':
    ensure => directory,
    owner  => 'root',
    group  => 'wheel',
    mode   => '0755',
  }
  file { '/etc/ssh/ssh_config.d/50-fleet.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'wheel',
    mode    => '0644',
    content => "Host *\n  ServerAliveInterval 60\n  ServerAliveCountMax 3\n",
    require => File['/etc/ssh/ssh_config.d'],
  }
}
