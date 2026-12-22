# One direction establishes the intended order.
file { '/tmp/fleet-cycle-a':
  ensure => file,
}
file { '/tmp/fleet-cycle-b':
  ensure  => file,
  require => File['/tmp/fleet-cycle-a'],
}
