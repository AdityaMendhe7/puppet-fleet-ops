# Optionally manage build-user preferences and a launchd heartbeat.
class profile::mac_build_agent (
  Pattern[/\A(?!root\z)[a-z_][a-z0-9_-]{0,31}\z/] $build_user,
  Pattern[/\A\/Users\/[a-z_][a-z0-9_-]{0,31}\z/] $build_home,
  Integer[1, 64] $xcode_parallel_jobs,
  Boolean $require_xcode_cli_tools,
  Boolean $manage_preferences,
  Boolean $manage_heartbeat,
) {
  if $facts['os']['family'] != 'Darwin' {
    fail('profile::mac_build_agent requires Darwin')
  }
  if $require_xcode_cli_tools and !$facts['fleet_xcode_cli_tools'] {
    fail('Xcode command line tools are required for this build agent')
  }

  if $manage_preferences {
    $preference = 'IDEBuildOperationMaxNumberOfConcurrentCompileTasks'
    $read_check = "/usr/bin/defaults read com.apple.dt.Xcode ${preference} 2>/dev/null | /usr/bin/grep -qx ${xcode_parallel_jobs}"
    exec { 'fleet-xcode-parallel-jobs':
      command     => "/usr/bin/defaults write com.apple.dt.Xcode ${preference} -int ${xcode_parallel_jobs}",
      unless      => "/bin/sh -c '${read_check}'",
      user        => $build_user,
      environment => ["HOME=${build_home}"],
      path        => ['/usr/bin', '/bin'],
    }
  }

  if $manage_heartbeat {
    $base = '/Library/Application Support/PuppetFleetOps'
    $script = "${base}/build-heartbeat.sh"
    $state = "${base}/state"
    $label = 'com.example.puppet-fleet.build-heartbeat'
    $plist = "/Library/LaunchDaemons/${label}.plist"

    file { $base:
      ensure => directory,
      owner  => 'root',
      group  => 'wheel',
      mode   => '0755',
    }
    file { $state:
      ensure  => directory,
      owner   => $build_user,
      group   => 'staff',
      mode    => '0750',
      require => File[$base],
    }
    file { $script:
      ensure  => file,
      owner   => 'root',
      group   => 'wheel',
      mode    => '0755',
      source  => 'puppet:///modules/profile/build-heartbeat.sh',
      require => File[$base],
    }
    file { $plist:
      ensure  => file,
      owner   => 'root',
      group   => 'wheel',
      mode    => '0644',
      content => epp('fleet/launchd.plist.epp', {
        'job' => {
          'label'             => $label,
          'program_arguments' => ['/bin/sh', $script],
          'run_at_load'       => true,
          'keep_alive'        => true,
          'user_name'         => $build_user,
        },
      }),
      require => File[$script],
    }
    service { $label:
      ensure    => running,
      enable    => true,
      provider  => launchd,
      require   => File[$state],
      subscribe => [File[$plist], File[$script]],
    }
  }
}
