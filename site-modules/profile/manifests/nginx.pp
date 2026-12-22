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
  file { '/etc/nginx/conf.d/fleet.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "server {\n  listen ${listen_port};\n  server_name ${server_name};\n  location / { return 200 'fleet web server\\n'; }\n}\n",
    require => File['/etc/nginx/conf.d'],
  }
  if $profile::base::manage_services {
    service { 'nginx':
      ensure    => running,
      enable    => true,
      subscribe => File['/etc/nginx/conf.d/fleet.conf'],
    }
  }
  if $profile::base::manage_packages {
    Package['nginx'] -> File['/etc/nginx']
  }
}
