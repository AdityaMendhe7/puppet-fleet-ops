class profile::ssh_hardening (
  Enum['yes', 'no', 'prohibit-password', 'forced-commands-only'] $permit_root_login,
  Enum['yes', 'no'] $password_authentication,
  String[1] $service_name,
) {
  if $profile::base::manage_packages {
    package { 'openssh-server':
      ensure => installed,
      before => File['/etc/ssh'],
    }
  }
  file { '/etc/ssh':
    ensure => directory,
    mode   => '0755',
  }
  file { '/etc/ssh/sshd_config.d':
    ensure  => directory,
    mode    => '0755',
    require => File['/etc/ssh'],
  }
  file { '/etc/ssh/sshd_config.d/50-fleet.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "PermitRootLogin ${permit_root_login}\nPasswordAuthentication ${password_authentication}\n",
    require => File['/etc/ssh/sshd_config.d'],
  }
  if $profile::base::manage_services {
    service { $service_name:
      ensure    => running,
      enable    => true,
      subscribe => File['/etc/ssh/sshd_config.d/50-fleet.conf'],
    }
  }
}
