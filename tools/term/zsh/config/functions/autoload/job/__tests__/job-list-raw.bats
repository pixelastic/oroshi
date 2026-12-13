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
  bats_mock systemctl

  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/scan.sh"
  chmod +x "$BATS_TMP_DIR/scripts/scan.sh"
}

@test "prints one line per job under hostile options" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name other --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-list-raw"
  local expected="$output"

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "$output" == "$expected" ]]
}

@test "leaves the options of the caller as they were" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-list-raw >/dev/null 2>&1; [[ -o bare_glob_qual ]] && echo on || echo off"
  [[ "$output" == "off" ]]
}
