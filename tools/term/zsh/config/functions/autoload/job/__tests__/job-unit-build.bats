bats_load_library 'helper'

@test "builds a timer that fires at the date, wakes the machine and does not catch up" {
  bats_run_zsh "job-unit-build timer --name scan --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=2099-01-02 03:04:00"* ]]
  [[ "$output" == *"WakeSystem=true"* ]]
  [[ "$output" == *"Persistent=false"* ]]
  [[ "$output" == *"Unit=oroshi-job-scan.service"* ]]
  [[ "$output" == *"WantedBy=timers.target"* ]]
}

@test "builds a service that runs the script through the run wrapper, from its own folder" {
  bats_run_zsh "job-unit-build service --name scan --date '2099-01-02 03:04' --script /opt/jobs/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Type=oneshot"* ]]
  [[ "$output" == *"WorkingDirectory=/opt/jobs"* ]]
  [[ "$output" == *"ExecStart=%h/.oroshi/scripts/bin/bin-zsh job-run --name scan --script \"/opt/jobs/scan.sh\""* ]]
  [[ "$output" != *"OROSHI_JOB_DEBUG"* ]]
}

@test "adds the debug environment variable with --debug" {
  bats_run_zsh "job-unit-build service --name scan --debug --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$output" == *"Environment=OROSHI_JOB_DEBUG=1"* ]]
}

@test "fails on an unknown unit kind" {
  bats_run_zsh "job-unit-build socket --name scan --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -ne 0 ]]
}

@test "builds a daily schedule from the time of the date" {
  bats_run_zsh "job-unit-build timer --name scan --daily --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=*-*-* 03:04:00"* ]]
}

@test "builds a weekly schedule from the weekday of the date" {
  bats_run_zsh "job-unit-build timer --name scan --weekly --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=Fri *-*-* 03:04:00"* ]]
}

@test "builds a monthly schedule from the day of the date" {
  bats_run_zsh "job-unit-build timer --name scan --monthly --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=*-*-02 03:04:00"* ]]
}
