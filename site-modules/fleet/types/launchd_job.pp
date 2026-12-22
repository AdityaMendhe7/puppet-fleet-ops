# Input for the launchd plist template. Phase 4 will manage the job itself.
type Fleet::Launchd_job = Struct[{
  'label'             => String[1],
  'program_arguments' => Array[String[1], 1],
  'run_at_load'       => Boolean,
}]
