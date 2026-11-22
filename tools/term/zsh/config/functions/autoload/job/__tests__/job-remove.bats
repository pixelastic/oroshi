bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Units and logs go in sandbox folders, never in the real ones
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  UNIT_FOLDER="$BATS_TMP_DIR/config/systemd/user"

  # systemctl records its calls. The service is running when the "running" file exists
  systemctl() {
    echo "$@" >>"$BATS_TMP_DIR/systemctl-calls"
    [[ "$2" == "is-active" && ! -f "$BATS_TMP_DIR/running" ]] && return 1
    return 0
  }
  bats_mock systemctl

  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/scan.sh"
  chmod +x "$BATS_TMP_DIR/scripts/scan.sh"
}

@test "removes the unit files and keeps the log folder" {
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  mkdir -p "$BATS_TMP_DIR/state/scan"
  echo "output" >"$BATS_TMP_DIR/state/scan/2026-01-01_10-00-00.stdout"
  echo '{"name":"scan","exitCode":0}' >"$BATS_TMP_DIR/state/history.jsonl"
  bats_run_zsh "job-remove scan"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.service" ]]
  [[ -f "$BATS_TMP_DIR/state/scan/2026-01-01_10-00-00.stdout" ]]
  [[ "$(<"$BATS_TMP_DIR/state/history.jsonl")" == '{"name":"scan","exitCode":0}' ]]
}

@test "stops the timer and reloads systemd" {
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-remove scan"
  grep --quiet "disable --now oroshi-job-scan.timer" "$BATS_TMP_DIR/systemctl-calls"
  [[ "$(tail -n 1 "$BATS_TMP_DIR/systemctl-calls")" == "--user daemon-reload" ]]
}

@test "refuses to remove a running job" {
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  touch "$BATS_TMP_DIR/running"
  bats_run_zsh "job-remove scan"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"running"* ]]
  [[ -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ -f "$UNIT_FOLDER/oroshi-job-scan.service" ]]
}

@test "fails with a clear error for an unknown job" {
  bats_run_zsh "job-remove missing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "fails when no name is given" {
  bats_run_zsh "job-remove"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"name"* ]]
}
