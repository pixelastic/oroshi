bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # State and units go in sandbox folders, never in the real ones
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  HISTORY="$BATS_TMP_DIR/state/jobs/history.jsonl"
  UNIT_FOLDER="$BATS_TMP_DIR/config/systemd/user"

  # systemctl remembers whether the timer is enabled, so no real timer ever starts
  systemctl() {
    case "$2" in
      enable) touch "$BATS_TMP_DIR/enabled" ;;
      disable) rm -f "$BATS_TMP_DIR/enabled" ;;
      is-enabled) [[ -f "$BATS_TMP_DIR/enabled" ]] ;;
    esac
    return 0
  }
  # job-run ends by checking the idle session. It is active here, so the machine never suspends
  loginctl() { echo no; }
  bats_mock systemctl loginctl

  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/ok.sh"
  printf '#!/usr/bin/env zsh\nexit 3\n' >"$BATS_TMP_DIR/scripts/fail.sh"
  printf '#!/usr/bin/env zsh\nsleep 5\n' >"$BATS_TMP_DIR/scripts/slow.sh"
  chmod +x "$BATS_TMP_DIR/scripts/ok.sh" "$BATS_TMP_DIR/scripts/fail.sh" "$BATS_TMP_DIR/scripts/slow.sh"
}

# The run goes on in the background, so the history fills a moment after the helper returns
wait_for_history() {
  local attempt
  for attempt in {1..50}; do
    [[ -s "$HISTORY" ]] && return 0
    sleep 0.1
  done
  return 1
}

@test "triggers a job and prints the start date of the run" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh --daily"
  bats_run_zsh "job-trigger scan"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}$ ]]
  wait_for_history
  bats_run_zsh "job-run-read --name scan --date '$output'"
  [[ "$status" -eq 0 ]]
}

@test "logs a triggered run in the history" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh --daily"
  bats_run_zsh "job-trigger scan"
  wait_for_history
  [[ "$(jq --raw-output '.name' "$HISTORY")" == "scan" ]]
  [[ "$(jq --raw-output '.script' "$HISTORY")" == "$BATS_TMP_DIR/scripts/fail.sh" ]]
  [[ "$(jq --raw-output '.exitCode' "$HISTORY")" == "3" ]]
}

@test "returns without waiting for the script" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/slow.sh --daily"
  local before=$SECONDS
  bats_run_zsh "job-trigger scan"
  [[ "$status" -eq 0 ]]
  [[ $((SECONDS - before)) -lt 4 ]]
}

@test "deletes a one-shot after a successful trigger" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/ok.sh"
  bats_run_zsh "job-trigger scan"
  [[ "$status" -eq 0 ]]
  wait_for_history
  local attempt
  for attempt in {1..50}; do
    [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]] && break
    sleep 0.1
  done
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ ! -f "$UNIT_FOLDER/oroshi-job-scan.service" ]]
}

@test "keeps a one-shot after a failed trigger" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-trigger scan"
  wait_for_history
  sleep 0.5
  [[ -f "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
}

@test "triggers an expired job" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh"
  sed --in-place "s/2099-01-02/2020-01-02/" "$UNIT_FOLDER/oroshi-job-scan.timer"
  bats_run_zsh "job-trigger scan"
  [[ "$status" -eq 0 ]]
  wait_for_history
}

@test "fails with a clear error for an unknown job" {
  bats_run_zsh "job-trigger missing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "fails when no name is given" {
  bats_run_zsh "job-trigger"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"job name is required"* ]]
}
