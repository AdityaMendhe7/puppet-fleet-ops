class role::linux_base {
  contain profile::base
  contain profile::ssh_hardening
  contain profile::users
  contain profile::sudo
  contain profile::time_sync
  contain profile::firewall
  contain profile::logrotate
  contain profile::monitoring

  Class['profile::base'] -> Class['profile::ssh_hardening']
  Class['profile::base'] -> Class['profile::users'] -> Class['profile::sudo']
  Class['profile::base'] -> Class['profile::time_sync']
  Class['profile::base'] -> Class['profile::firewall']
  Class['profile::base'] -> Class['profile::logrotate']
  Class['profile::base'] -> Class['profile::monitoring']
}
