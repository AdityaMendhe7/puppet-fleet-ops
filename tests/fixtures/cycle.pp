# Deliberately cyclic. Run only with --noop in the disposable lab.
file { '/tmp/fleet-cycle-a':
  ensure  => file,
  require => File['/tmp/fleet-cycle-b'],
}
file { '/tmp/fleet-cycle-b':
  ensure  => file,
  require => File['/tmp/fleet-cycle-a'],
}
