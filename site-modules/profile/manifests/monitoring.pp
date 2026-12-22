# Manage the node exporter package and service.
class profile::monitoring (
  String[1] $package_name,
  String[1] $service_name,
) {
  if $profile::base::manage_packages {
    package { $package_name:
      ensure => installed,
    }
  }
  if $profile::base::manage_services {
    service { $service_name:
      ensure => running,
      enable => true,
    }
    if $profile::base::manage_packages {
      Package[$package_name] -> Service[$service_name]
    }
  }
}
