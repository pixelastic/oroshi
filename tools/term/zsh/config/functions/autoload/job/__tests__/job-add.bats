bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Units go in a sandbox folder, never in the real systemd user folder
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  UNIT_FOLDER="$BATS_TMP_DIR/config/systemd/user"

  # systemctl records its calls and succeeds, so no real timer ever starts
  systemctl() { echo "$@" >>"$BATS_TMP_DIR/systemctl-calls"; }
  bats_mock systemctl

  # scan.sh is an executable script, notes.txt is not
  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/scan.sh"
  chmod +x "$BATS_TMP_DIR/scripts/scan.sh"
  echo "notes" >"$BATS_TMP_DIR/scripts/notes.txt"
}

@test "adds a one-shot job and writes its timer and service" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -eq 0 ]]
  [[ -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ -f "$UNIT_FOLDER/oroshi-job-scan.service" ]]
  grep --quiet "OnCalendar=2099-01-02 03:04:00" "$UNIT_FOLDER/oroshi-job-scan.timer"
}

@test "enables the timer" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -eq 0 ]]
  grep --quiet "enable --now oroshi-job-scan.timer" "$BATS_TMP_DIR/systemctl-calls"
}

@test "wakes the machine and does not catch up missed runs" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  grep --quiet "^WakeSystem=true$" "$UNIT_FOLDER/oroshi-job-scan.timer"
  grep --quiet "^Persistent=false$" "$UNIT_FOLDER/oroshi-job-scan.timer"
}

@test "refuses a past date" {
  bats_run_zsh "job-add --name scan --date '2020-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"past"* ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
}

@test "refuses a name that already exists" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name scan --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"exists"* ]]
  grep --quiet "OnCalendar=2099-01-02" "$UNIT_FOLDER/oroshi-job-scan.timer"
}

@test "refuses a name with characters other than lowercase, digits and dashes" {
  bats_run_zsh "job-add --name 'Scan_1' --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"name"* ]]
  [[ ! -d "$UNIT_FOLDER" ]]
}

@test "refuses a script that does not exist" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/missing.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
}

@test "refuses a script that is not executable" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/notes.txt"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"executable"* ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
}

@test "refuses a date that is not YYYY-MM-DD HH:MM" {
  bats_run_zsh "job-add --name scan --date 'tomorrow' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"YYYY-MM-DD HH:MM"* ]]
}

@test "stores the absolute path of the script" {
  bats_run_zsh "cd $BATS_TMP_DIR/scripts && job-add --name scan --date '2099-01-02 03:04' --script ./scan.sh"
  [[ "$status" -eq 0 ]]
  grep --quiet "^ExecStart=.* --script \"$BATS_TMP_DIR/scripts/scan.sh\"$" "$UNIT_FOLDER/oroshi-job-scan.service"
}

@test "uses the folder of the script as working directory" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  grep --quiet "^WorkingDirectory=$BATS_TMP_DIR/scripts$" "$UNIT_FOLDER/oroshi-job-scan.service"
}

@test "sets the debug flag as an environment variable with --debug" {
  bats_run_zsh "job-add --name scan --debug --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  grep --quiet "^Environment=OROSHI_JOB_DEBUG=1$" "$UNIT_FOLDER/oroshi-job-scan.service"
}

@test "sets no debug environment variable with --no-debug" {
  bats_run_zsh "job-add --name scan --no-debug --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -eq 0 ]]
  run ! grep --quiet "OROSHI_JOB_DEBUG" "$UNIT_FOLDER/oroshi-job-scan.service"
}

@test "rejects --debug with --no-debug" {
  bats_run_zsh "job-add --name scan --debug --no-debug --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -eq 1 ]]
}

@test "adds a recurring job with a repeating calendar for each recurrence flag" {
  bats_run_zsh "job-add --name daily --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name weekly --weekly --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name monthly --monthly --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -eq 0 ]]
  grep --quiet "OnCalendar=\*-\*-\* 03:04:00" "$UNIT_FOLDER/oroshi-job-daily.timer"
  grep --quiet "OnCalendar=Fri \*-\*-\* 03:04:00" "$UNIT_FOLDER/oroshi-job-weekly.timer"
  grep --quiet "OnCalendar=\*-\*-02 03:04:00" "$UNIT_FOLDER/oroshi-job-monthly.timer"
}

@test "refuses two recurrence flags" {
  bats_run_zsh "job-add --name scan --daily --weekly --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"one"* ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
}

@test "accepts a past start date for a recurring job" {
  bats_run_zsh "job-add --name scan --daily --date '2020-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  [[ "$status" -eq 0 ]]
  grep --quiet "OnCalendar=\*-\*-\* 03:04:00" "$UNIT_FOLDER/oroshi-job-scan.timer"
}
