# A small managed resource that proves catalog delivery and Hiera lookup.
class fleet_bootstrap (
  String[1] $message,
) {
  file { '/etc/puppet-fleet-ops.txt':
    ensure => file,
    owner  => 'root',
    group  => 'root',
    mode   => '0644',
    content => "${message}\n",
  }
}
