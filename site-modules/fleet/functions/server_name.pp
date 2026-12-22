# Normalize and validate a DNS name before inserting it into nginx config.
function fleet::server_name(String[1, 253] $name) >> String[1] {
  $normalized = downcase($name)
  $labels = split($normalized, '[.]')
  $valid_labels = $labels.all |String $label| {
    $label =~ Pattern[/\A[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\z/]
  }
  $valid_shape = $normalized =~ Pattern[/\A[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?\z/]
  if $normalized != '_' and (!$valid_shape or !$valid_labels) {
    fail("Invalid nginx server name: ${name}")
  }
  $normalized
}
