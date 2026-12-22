# Manage nginx and its fleet virtual host.
class profile::nginx (
  Integer[1, 65535] $listen_port,
  String[1] $server_name,
) {
  if $profile::base::manage_packages {
    package { 'nginx':
      ensure => installed,
    }
  }
  file { '/etc/nginx':
    ensure => directory,
    mode   => '0755',
  }
  file { '/etc/nginx/conf.d':
    ensure  => directory,
    mode    => '0755',
    require => File['/etc/nginx'],
  }
  $valid_name = fleet::server_name($server_name)
  $notify_service = if $profile::base::manage_services { 'nginx' } else { undef }
  fleet::app_config { '/etc/nginx/conf.d/fleet.conf':
    content      => epp('fleet/nginx.conf.epp', {
      'listen_port' => $listen_port,
      'server_name' => $valid_name,
    }),
    service_name => $notify_service,
    require      => File['/etc/nginx/conf.d'],
  }
  if $profile::base::manage_services {
    service { 'nginx':
      ensure => running,
      enable => true,
    }
  }
  if $profile::base::manage_packages {
    Package['nginx'] -> File['/etc/nginx']
  }
}
