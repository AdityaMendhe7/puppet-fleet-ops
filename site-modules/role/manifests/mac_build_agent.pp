# Compose the macOS baseline and build-agent profiles.
class role::mac_build_agent {
  contain profile::macos_base
  contain profile::mac_build_agent

  Class['profile::macos_base'] -> Class['profile::mac_build_agent']
}
