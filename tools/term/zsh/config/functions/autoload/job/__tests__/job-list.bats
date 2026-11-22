bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Units go in a sandbox folder, never in the real systemd user folder
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"

  # systemctl succeeds for every call, so every timer reads as enabled
  systemctl() { return 0; }

  # The sandbox script path is longer than the default 80 columns of the table
  terminal-width() {
    REPLY=300
    [[ "$1" != "--reply" ]] && echo 300
    return 0
  }
  bats_mock systemctl terminal-width

  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/scan.sh"
  chmod +x "$BATS_TMP_DIR/scripts/scan.sh"
}

@test "lists a scheduled job with its next run" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == "scan  one-shot  scheduled  2099-01-02 03:04  never  $BATS_TMP_DIR/scripts/scan.sh" ]]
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
  systemctl() { return 1; }
  bats_mock systemctl
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "paused" ]]
}

@test "prints nothing when there is no job" {
  bats_run_zsh "job-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
