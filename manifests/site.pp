# Classify each node once using the fleet inventory in Hiera.
node default {
  $signed_role = $trusted['extensions']['pp_role']
  $fleet_role = if $signed_role {
    $signed_role
  } else {
    lookup('fleet::role', String[1])
  }
  unless $fleet_role in ['linux_base', 'web_server', 'mac_build_agent'] {
    fail("Unsupported fleet role: ${fleet_role}")
  }
  include "role::${fleet_role}"
}
