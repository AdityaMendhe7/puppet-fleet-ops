# Manage per-account Linux sudo policy files.
class profile::sudo (
  Hash[Pattern[/\A[a-z_][a-z0-9_-]*\z/], String[1]] $rules,
) {
  if $profile::base::manage_packages {
    package { 'sudo':
      ensure => installed,
      before => File['/etc/sudoers.d'],
    }
  }
  file { '/etc/sudoers.d':
    ensure => directory,
    owner  => 'root',
    group  => 'root',
    mode   => '0750',
  }
  $rules.each |String $username, String $command| {
    file { "/etc/sudoers.d/fleet-${username}":
      ensure  => file,
      owner   => 'root',
      group   => 'root',
      mode    => '0440',
      content => "${username} ALL=(root) ${command}\n",
      require => File['/etc/sudoers.d'],
    }
  }
}
