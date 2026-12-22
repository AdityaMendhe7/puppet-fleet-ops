# Manage the Linux nftables policy and service.
class profile::firewall (
  Pattern[/\A\//] $config_path,
  Array[Integer[1, 65535], 1] $tcp_ports,
) {
  if $profile::base::manage_packages {
    package { 'nftables':
      ensure => installed,
    }
  }
  $ports = $tcp_ports.join(', ')
  $config = @("NFT")
    # Managed by Puppet. This policy replaces the entire nftables ruleset.
    flush ruleset
    table inet fleet {
      chain input {
        type filter hook input priority 0; policy drop;
        iifname "lo" accept
        ct state established,related accept
        ct state invalid drop
        meta l4proto { icmp, ipv6-icmp } accept
        tcp dport { ${ports} } accept
      }
      chain forward {
        type filter hook forward priority 0; policy drop;
      }
      chain output {
        type filter hook output priority 0; policy accept;
      }
    }
    | NFT
  file { $config_path:
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0600',
    content => $config,
  }
  if $profile::base::manage_packages {
    Package['nftables'] -> File[$config_path]
  }
  if $profile::base::manage_services {
    service { 'nftables':
      ensure    => running,
      enable    => true,
      subscribe => File[$config_path],
    }
  }
}
