# Manage a configuration file and optionally refresh its service on change.
define fleet::app_config (
  String $content,
  Fleet::File_mode $mode = '0644',
  Optional[String[1]] $service_name = undef,
) {
  assert_type(Pattern[/\A\//], $title)
  $notification = if $service_name {
    Service[$service_name]
  } else {
    undef
  }

  file { $title:
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => $mode,
    content => $content,
    tag     => 'fleet_managed_config',
    notify  => $notification,
  }
}
