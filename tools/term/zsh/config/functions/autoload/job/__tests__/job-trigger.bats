bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # State and units go in sandbox folders, never in the real ones
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  HISTORY="$BATS_TMP_DIR/state/jobs/history.jsonl"
  UNIT_FOLDER="$BATS_TMP_DIR/config/systemd/user"

  # systemctl remembers whether the timer is enabled as a wants link, like systemd, so no real timer ever starts
  systemctl() {
    case "$2" in
      enable) mkdir -p "$BATS_TMP_DIR/config/systemd/user/timers.target.wants" && touch "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4" ;;
      disable) rm -f "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4" ;;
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

@test "triggers a job under hostile options" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh --daily"
  bats_run_zsh "job-add --name other --date '2099-02-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh --daily"
  bats_run_zsh "job-trigger other"
  wait_for_history

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-trigger scan; [[ -o bare_glob_qual ]] && echo on || echo off"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}$ ]]
  [[ "${lines[1]}" == "off" ]]
  local attempt
  for attempt in {1..50}; do
    [[ "$(wc --lines <"$HISTORY")" -ge 2 ]] && break
    sleep 0.1
  done

  # Both runs log the same script and exit code, whatever the options of the caller
  [[ "$(jq --raw-output --slurp 'map(.name) | sort | join(",")' "$HISTORY")" == "other,scan" ]]
  [[ "$(jq --raw-output --slurp 'map(.script) | unique | length' "$HISTORY")" == "1" ]]
  [[ "$(jq --raw-output '.script' "$HISTORY" | head --lines 1)" == "$BATS_TMP_DIR/scripts/fail.sh" ]]
  [[ "$(jq --raw-output --slurp 'map(.exitCode) | unique | join(",")' "$HISTORY")" == "3" ]]
}
