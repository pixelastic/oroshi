bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # loginctl prints the idle hint of the user. The test changes it by writing the file
  echo yes >"$BATS_TMP_DIR/idle"
  loginctl() { cat "$BATS_TMP_DIR/idle"; }

  # sleep returns at once and records its duration. Input arrives at the sleep named in "input-at"
  sleep() {
    echo "$1" >>"$BATS_TMP_DIR/sleep-calls"
    [[ "$(wc --lines <"$BATS_TMP_DIR/sleep-calls")" == "$(cat "$BATS_TMP_DIR/input-at" 2>/dev/null)" ]] && echo no >"$BATS_TMP_DIR/idle"
    return 0
  }

  # systemctl records its calls, so the machine never suspends
  systemctl() {
    echo "$@" >>"$BATS_TMP_DIR/systemctl-calls"
    return 0
  }
  bats_mock loginctl sleep systemctl
}

@test "suspends the machine after five idle minutes" {
  bats_run_zsh "job-suspend-idle"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/systemctl-calls")" == "suspend" ]]
  [[ "$(awk '{ total += $1 } END { print total }' "$BATS_TMP_DIR/sleep-calls")" -eq 300 ]]
}

@test "does not suspend when the session is active" {
  echo no >"$BATS_TMP_DIR/idle"
  bats_run_zsh "job-suspend-idle"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/systemctl-calls" ]]
}

@test "cancels the pending suspend when input arrives before it" {
  echo 3 >"$BATS_TMP_DIR/input-at"
  bats_run_zsh "job-suspend-idle"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/systemctl-calls" ]]
}

@test "cancels the pending suspend when input arrives during the last seconds" {
  echo 30 >"$BATS_TMP_DIR/input-at"
  bats_run_zsh "job-suspend-idle"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/systemctl-calls" ]]
}
