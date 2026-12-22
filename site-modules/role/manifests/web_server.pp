class role::web_server {
  contain role::linux_base
  contain profile::nginx

  Class['role::linux_base'] -> Class['profile::nginx']
}
