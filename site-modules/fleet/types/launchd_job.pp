# Input for the launchd plist template.
type Fleet::Launchd_job = Struct[{
  'label'             => String[1],
  'program_arguments' => Array[String[1], 1],
  'run_at_load'       => Boolean,
  Optional['user_name']  => String[1],
  Optional['keep_alive'] => Boolean,
}]
