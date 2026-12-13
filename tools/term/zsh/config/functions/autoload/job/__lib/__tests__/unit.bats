bats_load_library 'helper'

setup() {
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/job/__lib/unit.zsh'"
}

run_build() {
  bats_run_zsh "$sourcePrefix && job-unit-build $*"
}

@test "builds a timer that fires at the date, wakes the machine and does not catch up" {
  run_build "timer --name scan --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=2099-01-02 03:04:00"* ]]
  [[ "$output" == *"WakeSystem=true"* ]]
  [[ "$output" == *"Persistent=false"* ]]
  [[ "$output" == *"Unit=oroshi-job-scan.service"* ]]
  [[ "$output" == *"WantedBy=timers.target"* ]]
}

@test "builds a service that runs the script through the run wrapper, from its own folder" {
  run_build "service --name scan --date '2099-01-02 03:04' --script /opt/jobs/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Type=oneshot"* ]]
  [[ "$output" == *"WorkingDirectory=/opt/jobs"* ]]
  [[ "$output" == *"ExecStart=%h/.oroshi/scripts/bin/bin-zsh job-run --name scan --script \"/opt/jobs/scan.sh\""* ]]
  [[ "$output" != *"OROSHI_JOB_DEBUG"* ]]
}

@test "adds the debug environment variable with --debug" {
  run_build "service --name scan --debug --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$output" == *"Environment=OROSHI_JOB_DEBUG=1"* ]]
}

@test "fails on an unknown unit kind" {
  run_build "socket --name scan --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -ne 0 ]]
}

@test "builds a daily schedule from the time of the date" {
  run_build "timer --name scan --daily --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=*-*-* 03:04:00"* ]]
}

@test "builds a weekly schedule from the weekday of the date" {
  run_build "timer --name scan --weekly --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=Fri *-*-* 03:04:00"* ]]
}

@test "builds a monthly schedule from the day of the date" {
  run_build "timer --name scan --monthly --date '2099-01-02 03:04' --script /opt/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OnCalendar=*-*-02 03:04:00"* ]]
}

@test "prints the systemd user folder under the config home" {
  bats_run_zsh "$sourcePrefix && XDG_CONFIG_HOME=/cfg job-unit-folder"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "/cfg/systemd/user" ]]
}

@test "falls back to the .config folder of the home" {
  bats_run_zsh "$sourcePrefix && HOME=/home/x XDG_CONFIG_HOME= job-unit-folder"
  [[ "$output" == "/home/x/.config/systemd/user" ]]
}

@test "next run of a daily calendar is a future time at the calendar hour" {
  bats_run_zsh "$sourcePrefix && job-unit-next-run '*-*-* 03:04:00'"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ 03:04$ ]]
  [[ $(date --date "$output" +%s) -gt $(date +%s) ]]
  [[ $(date --date "$output" +%s) -le $(date --date "+1 day 1 minute" +%s) ]]
}

@test "next run of a weekly calendar falls on the calendar weekday" {
  bats_run_zsh "$sourcePrefix && job-unit-next-run 'Mon *-*-* 03:04:00'"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ 03:04$ ]]
  [[ "$(LC_ALL=C date --date "$output" +%a)" == "Mon" ]]
  [[ $(date --date "$output" +%s) -gt $(date +%s) ]]
}

@test "next run of a monthly calendar falls on the calendar day" {
  bats_run_zsh "$sourcePrefix && job-unit-next-run '*-*-15 03:04:00'"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{4}-[0-9]{2}-15\ 03:04$ ]]
  [[ $(date --date "$output" +%s) -gt $(date +%s) ]]
}

@test "next run of a monthly calendar skips the months without that day" {
  bats_run_zsh "$sourcePrefix && job-unit-next-run '*-*-31 03:04:00'"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{4}-[0-9]{2}-31\ 03:04$ ]]
}
