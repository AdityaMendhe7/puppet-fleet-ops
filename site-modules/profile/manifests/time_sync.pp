# Manage chrony configuration and service.
class profile::time_sync (
  Array[String[1], 1] $servers,
  String[1] $service_name,
  Pattern[/\A\//] $config_path,
) {
  if $profile::base::manage_packages {
    package { 'chrony':
      ensure => installed,
    }
  }
  if $facts['os']['family'] == 'Debian' {
    file { '/etc/chrony':
      ensure => directory,
      mode   => '0755',
    }
  }
  $server_lines = $servers.map |String $server| { "server ${server} iburst" }.join("\n")
  file { $config_path:
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "${server_lines}\ndriftfile /var/lib/chrony/drift\nmakestep 1.0 3\n",
  }
  if $profile::base::manage_packages {
    Package['chrony'] -> File[$config_path]
  }
  if $profile::base::manage_services {
    service { $service_name:
      ensure => running,
      enable => true,
    }
    File[$config_path] ~> Service[$service_name]
  }
}
