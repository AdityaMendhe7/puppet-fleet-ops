# Run with the fleet module on the modulepath.
if fleet::server_name('Web.Fleet.Example') != 'web.fleet.example' {
  fail('DNS normalization failed')
}
if fleet::server_name('_') != '_' {
  fail('nginx default server name failed')
}
assert_type(Fleet::File_mode, '0644')
$job = {
  'label'             => 'example.fleet',
  'program_arguments' => ['/usr/bin/example', 'a&b'],
  'run_at_load'       => true,
}
assert_type(Fleet::Launchd_job, $job)
$plist = epp('fleet/launchd.plist.epp', { 'job' => $job })
if $plist !~ /<true\/>/ or $plist !~ /a&amp;b/ {
  fail('launchd plist rendering failed')
}
$disabled_job = $job + { 'run_at_load' => false }
$disabled_plist = epp('fleet/launchd.plist.epp', { 'job' => $disabled_job })
if $disabled_plist !~ /<false\/>/ {
  fail('launchd false value rendering failed')
}
notice('Fleet language assertions passed')
