bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Units go in a sandbox folder, never in the real systemd user folder
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"

  # systemctl remembers whether the timer is enabled as a wants link, like systemd, so no real timer ever starts
  systemctl() {
    case "$2" in
      enable) mkdir -p "$BATS_TMP_DIR/config/systemd/user/timers.target.wants" && touch "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4" ;;
      disable) rm -f "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4" ;;
    esac
  }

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

@test "pauses a scheduled job and lists it as paused" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-pause scan"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/config/systemd/user/oroshi-job-scan.timer" ]]
  [[ -f "$BATS_TMP_DIR/config/systemd/user/oroshi-job-scan.service" ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "paused" ]]
}

@test "refuses to pause an expired job" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  sed --in-place "s/2099-01-02/2020-01-02/" "$BATS_TMP_DIR/config/systemd/user/oroshi-job-scan.timer"
  bats_run_zsh "job-pause scan"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"expired"* ]]
  [[ "$output" == *"job-update"* ]]
  [[ "$output" == *"job-trigger"* ]]
}

@test "fails with a clear error for an unknown job" {
  bats_run_zsh "job-pause missing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "fails when no name is given" {
  bats_run_zsh "job-pause"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"name"* ]]
}
