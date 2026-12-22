# Compose the Linux baseline profiles in dependency order.
class role::linux_base {
  contain profile::base
  contain profile::ssh_hardening
  contain profile::users
  contain profile::sudo
  contain profile::time_sync
  contain profile::firewall
  contain profile::logrotate
  contain profile::monitoring

  fleet::anchor { 'linux_base::profiles_begin': }
  fleet::anchor { 'linux_base::profiles_end': }

  Class['profile::base'] -> Fleet::Anchor['linux_base::profiles_begin']
  Fleet::Anchor['linux_base::profiles_begin'] -> Class['profile::ssh_hardening']
  Fleet::Anchor['linux_base::profiles_begin'] -> Class['profile::users'] -> Class['profile::sudo']
  Fleet::Anchor['linux_base::profiles_begin'] -> Class['profile::time_sync']
  Fleet::Anchor['linux_base::profiles_begin'] -> Class['profile::firewall']
  Fleet::Anchor['linux_base::profiles_begin'] -> Class['profile::logrotate']
  Fleet::Anchor['linux_base::profiles_begin'] -> Class['profile::monitoring']
  Class['profile::ssh_hardening', 'profile::sudo', 'profile::time_sync',
    'profile::firewall', 'profile::logrotate', 'profile::monitoring']
  -> Fleet::Anchor['linux_base::profiles_end']
}
