# Configure rotation for fleet application logs.
class profile::logrotate (
  Integer[1, 365] $retention,
) {
  if $profile::base::manage_packages {
    package { 'logrotate':
      ensure => installed,
    }
  }
  file { '/etc/logrotate.d':
    ensure => directory,
    mode   => '0755',
  }
  file { '/etc/logrotate.d/fleet':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "/var/log/fleet/*.log {\n  weekly\n  rotate ${retention}\n  missingok\n  notifempty\n  compress\n}\n",
    require => File['/etc/logrotate.d'],
  }
}
