bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Units go in a sandbox folder, never in the real systemd user folder
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"

  # systemctl enable links the timer in the wants folder, like systemd does
  systemctl() {
    [[ "$2" == "enable" ]] && mkdir -p "$BATS_TMP_DIR/config/systemd/user/timers.target.wants" && touch "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4"
    return 0
  }

  # The sandbox script path is longer than the default 80 columns of the table
  terminal-width() {
    REPLY=300
    [[ "$1" != "--reply" ]] && echo 300
    return 0
  }
  # job-run ends by checking the idle session. It is active here, so the machine never suspends
  loginctl() { echo no; }
  bats_mock systemctl terminal-width loginctl

  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/scan.sh"
  chmod +x "$BATS_TMP_DIR/scripts/scan.sh"
}

@test "lists a scheduled job with its next run" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == *" scan  "* ]]
  [[ "${lines[0]}" == *"/scripts/scan.sh  in "* ]]
}

@test "prints the same fields as JSON with --json" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list --json"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.[0].name' <<<"$output")" == "scan" ]]
  [[ "$(jq --raw-output '.[0].type' <<<"$output")" == "one-shot" ]]
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "scheduled" ]]
  [[ "$(jq --raw-output '.[0].nextRun' <<<"$output")" == "2099-01-02 03:04" ]]
  [[ "$(jq --raw-output '.[0].lastResult' <<<"$output")" == "never" ]]
  [[ "$(jq --raw-output '.[0].script' <<<"$output")" == "$BATS_TMP_DIR/scripts/scan.sh" ]]
}

@test "limits the output to one job when given a name" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name other --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list other --json"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output 'length' <<<"$output")" == "1" ]]
  [[ "$(jq --raw-output '.[0].name' <<<"$output")" == "other" ]]
}

@test "fails when the named job does not exist" {
  bats_run_zsh "job-list missing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "marks a one-shot whose date passed as expired" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  sed --in-place "s/2099-01-02/2020-01-02/" "$BATS_TMP_DIR/config/systemd/user/oroshi-job-scan.timer"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "expired" ]]
  [[ "$(jq --raw-output '.[0].nextRun' <<<"$output")" == "" ]]
}

@test "marks a job whose timer is not enabled as paused" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  rm "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/oroshi-job-scan.timer"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "paused" ]]
}

@test "prints nothing when there is no job" {
  bats_run_zsh "job-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "shows failed with the exit code in the list after a failure" {
  printf '#!/usr/bin/env zsh\nexit 3\n' >"$BATS_TMP_DIR/scripts/fail.sh"
  chmod +x "$BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].lastResult' <<<"$output")" =~ ^failed\ \(exit\ 3\ at\ [0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2},\ 1\ consecutive\ failure\)$ ]]
}

@test "shows ok in the list after a success" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  # A one-shot deletes itself after a success, so the run comes from the history
  mkdir -p "$BATS_TMP_DIR/state/jobs"
  echo '{"name":"scan","exitCode":0,"start":"2099-01-01T00:00:00"}' >"$BATS_TMP_DIR/state/jobs/history.jsonl"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].lastResult' <<<"$output")" == "ok" ]]
}

@test "reads the script of a job from its service" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].script' <<<"$output")" == "$BATS_TMP_DIR/scripts/scan.sh" ]]
}

@test "shows a recurring job with a past start date at its next occurrence" {
  bats_run_zsh "job-add --name scan --daily --date '2020-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].type' <<<"$output")" == "recurring" ]]
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "scheduled" ]]
  local nextRun="$(jq --raw-output '.[0].nextRun' <<<"$output")"
  [[ "$nextRun" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ 03:04$ ]]
  [[ $(date --date "$nextRun" +%s) -gt $(date +%s) ]]
}

@test "counts consecutive failures after repeated failed runs" {
  printf '#!/usr/bin/env zsh\nexit 3\n' >"$BATS_TMP_DIR/scripts/fail.sh"
  chmod +x "$BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].lastResult' <<<"$output")" =~ ^failed\ \(exit\ 3\ at\ [0-9-]+\ [0-9:]+,\ 3\ consecutive\ failures\)$ ]]
}

@test "resets the failure count after a success" {
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  mkdir -p "$BATS_TMP_DIR/state/jobs"
  {
    echo '{"name":"scan","exitCode":1,"start":"2099-01-01T00:00:00"}'
    echo '{"name":"scan","exitCode":1,"start":"2099-01-01T00:01:00"}'
    echo '{"name":"scan","exitCode":0,"start":"2099-01-01T00:02:00"}'
    echo '{"name":"scan","exitCode":1,"start":"2099-01-01T00:03:00"}'
    echo '{"name":"other","exitCode":1,"start":"2099-01-01T00:04:00"}'
  } >"$BATS_TMP_DIR/state/jobs/history.jsonl"
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].lastResult' <<<"$output")" == "failed (exit 1 at 2099-01-01 00:03, 1 consecutive failure)" ]]
}

@test "lists every job when the caller disables bare glob qualifiers" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name other --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list | text-ansi-remove"
  local expected="$output"

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-list | text-ansi-remove; [[ -o bare_glob_qual ]] && echo on || echo off"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$expected"$'\n'"off" ]]
}

@test "lists every job and no job named * with --json under hostile options" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name other --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list --json"
  local expected="$output"

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-list --json"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output 'length' <<<"$output")" == "2" ]]
  [[ "$(jq --raw-output 'map(.name) | sort | join(",")' <<<"$output")" == "other,scan" ]]
  [[ "$output" == "$expected" ]]
}

@test "lists the runs of the last 24 hours before the next runs in one table, ignoring older runs" {
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name later --date '2099-03-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name sooner --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  mkdir -p "$BATS_TMP_DIR/state/jobs"
  local recent="$(date --date '2 hours ago' +%Y-%m-%dT%H:%M:%S)"
  local old="$(date --date '30 hours ago' +%Y-%m-%dT%H:%M:%S)"
  {
    echo "{\"name\":\"ancient\",\"script\":\"/a/b/c\",\"exitCode\":0,\"start\":\"$old\"}"
    echo "{\"name\":\"scan\",\"script\":\"/a/b/c\",\"exitCode\":0,\"start\":\"$recent\"}"
  } >"$BATS_TMP_DIR/state/jobs/history.jsonl"
  bats_run_zsh "job-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"ancient"* ]]
  [[ "${lines[0]}" == *" scan "* ]]
  [[ "${lines[0]}" == *"a/b/c"* ]]
  [[ "${lines[1]}" == *" scan "* ]]
  [[ "${lines[2]}" == *" sooner "* ]]
  [[ "${lines[3]}" == *" later "* ]]
}
