# Run only with --noop. The service is a catalog reference for refresh testing.
service { 'fleet-test-service': }
fleet::app_config { '/tmp/fleet-language-config':
  content      => 'training configuration',
  service_name => 'fleet-test-service',
}
File <| tag == 'fleet_managed_config' |> {
  backup => false,
}
