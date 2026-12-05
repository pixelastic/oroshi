bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # logind accepts the lock at once, and sleep returns at once
  echo 0 >"$BATS_TMP_DIR/refusals"
  # systemd-inhibit records its calls, and refuses the lock while refusals is above 0
  # When it accepts, it runs the command that follows its flags
  systemd-inhibit() {
    echo "$@" >>"$BATS_TMP_DIR/inhibit-calls"
    local refusals="$(<"$BATS_TMP_DIR/refusals")"
    if (( refusals > 0 )); then
      echo $((refusals - 1)) >"$BATS_TMP_DIR/refusals"
      return 1
    fi
    while [[ "$1" == --* ]]; do shift; done
    "$@"
  }
  sleep() { echo "$@" >>"$BATS_TMP_DIR/sleep-calls"; }
  logger() { echo "logger $*" >>"$BATS_TMP_DIR/events"; }
  bats_mock systemd-inhibit sleep logger

  # ok.sh and fail.sh log their arguments and a "command" event, fail.sh exits 3
  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\necho "$@" >"$BATS_TMP_DIR/args"\necho command >>"$BATS_TMP_DIR/events"\n' >"$BATS_TMP_DIR/scripts/ok.sh"
  printf '#!/usr/bin/env zsh\necho command >>"$BATS_TMP_DIR/events"\nexit 3\n' >"$BATS_TMP_DIR/scripts/fail.sh"
  chmod +x "$BATS_TMP_DIR/scripts/ok.sh" "$BATS_TMP_DIR/scripts/fail.sh"
}

@test "runs the command under the lock on the first probe" {
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/inhibit-calls")" -eq 2 ]]
  local lockedCall="$(tail -1 "$BATS_TMP_DIR/inhibit-calls")"
  [[ "$lockedCall" == "--what=sleep:idle:handle-lid-switch --mode=block $BATS_TMP_DIR/scripts/ok.sh" ]]
  [[ ! -e "$BATS_TMP_DIR/sleep-calls" ]]
  [[ "$(<"$BATS_TMP_DIR/events")" == "command" ]]
}

@test "retries the probe until logind accepts, then runs the command" {
  echo 3 >"$BATS_TMP_DIR/refusals"
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  # 3 refused probes, 1 good probe, then the command
  [[ "$(wc --lines <"$BATS_TMP_DIR/inhibit-calls")" -eq 5 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/sleep-calls")" -eq 3 ]]
  [[ "$(<"$BATS_TMP_DIR/sleep-calls")" == *"1"* ]]
  [[ "$(<"$BATS_TMP_DIR/events")" == "command" ]]
}

@test "logs a journal warning after 120 seconds when logind never accepts" {
  echo 100000 >"$BATS_TMP_DIR/refusals"
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/sleep-calls")" -eq 120 ]]
  [[ "$(grep --count '^logger --tag oroshi-job' "$BATS_TMP_DIR/events")" -eq 1 ]]
}

@test "runs the command with no lock after the warning" {
  echo 100000 >"$BATS_TMP_DIR/refusals"
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(head -1 "$BATS_TMP_DIR/events")" == logger* ]]
  [[ "$(tail -1 "$BATS_TMP_DIR/events")" == "command" ]]
  # Every call to systemd-inhibit is a probe, none carries the command
  [[ "$(<"$BATS_TMP_DIR/inhibit-calls")" != *"ok.sh"* ]]
}

@test "passes the arguments to the command" {
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh one 'two words'"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/args")" == "one two words" ]]
}

@test "exits with the exit code of the command" {
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$status" -eq 3 ]]
}

@test "exits with the exit code of the command when it runs with no lock" {
  echo 100000 >"$BATS_TMP_DIR/refusals"
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$status" -eq 3 ]]
}

@test "does not retry when the command fails after a good probe" {
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$status" -eq 3 ]]
  # 1 good probe, 1 command
  [[ "$(wc --lines <"$BATS_TMP_DIR/inhibit-calls")" -eq 2 ]]
  [[ "$(<"$BATS_TMP_DIR/events")" == "command" ]]
  [[ ! -e "$BATS_TMP_DIR/sleep-calls" ]]
}

# First argument is a help flag
@test "prints the documentation with --help as first argument" {
  bats_run_zsh "job-inhibit-run --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Run a command under the sleep lock, so the machine does not suspend during the run"* ]]
  [[ "$output" == *"Usage:"* ]]
}

@test "prints the documentation with -h as first argument" {
  bats_run_zsh "job-inhibit-run -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Run a command under the sleep lock, so the machine does not suspend during the run"* ]]
  [[ "$output" == *"Usage:"* ]]
}

@test "does not run any command when the first argument is a help flag" {
  bats_run_zsh "job-inhibit-run --help $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/inhibit-calls" ]]
  [[ ! -e "$BATS_TMP_DIR/events" ]]
}

# Help flag comes later
@test "forwards --help to the command when it is not the first argument" {
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh --help"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/args")" == "--help" ]]
}

@test "forwards -h to the command when it is not the first argument" {
  bats_run_zsh "job-inhibit-run $BATS_TMP_DIR/scripts/ok.sh -h"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/args")" == "-h" ]]
}
