bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  # The tests may run inside the sandbox
  unset OROSHI_SANDBOX
  export REAL_WEB_CHROME_PORT=39299
  export REAL_WEB_CHROME_ATTEMPTS=5
  export CALLS="$BATS_TMP_DIR/calls"

  # Chrome answers the port once the detached launch happened. No fake server runs.
  export CHROME_UP="$BATS_TMP_DIR/chrome-up"
  curl() { [[ -f "$CHROME_UP" ]]; }
  process-detach() {
    print -r -- "$*" >>"$CALLS"
    touch "$CHROME_UP"
  }
  bats_mock curl process-detach
}

@test "succeeds silently and launches nothing when Chrome runs" {
  touch "$CHROME_UP"
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ ! -f "$CALLS" ]]
}

@test "starts Chrome with the launcher on the default profile folder" {
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"/tools/ai/dev-browser/chrome --user-data-dir=$HOME/.dev-browser/v1/chrome-profiles/chrome" ]]
}

@test "starts Chrome outside the unit of the caller" {
  bats_run_zsh "real-web-start"
  [[ "$(cat "$CALLS")" == "systemd-run --user --scope "* ]]
}

@test "waits until the port answers" {
  # Chrome answers on the third probe only
  curl() {
    print -r -- probe >>"$BATS_TMP_DIR/probes"
    [[ "$(wc --lines <"$BATS_TMP_DIR/probes")" -ge 3 ]]
  }
  bats_mock curl
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
}

@test "starts Chrome once when called twice" {
  bats_run_zsh "real-web-start; real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$CALLS")" -eq 1 ]]
}

@test "fails with a message that names the port when Chrome never answers" {
  process-detach() { print -r -- "$*" >>"$CALLS"; }
  bats_mock process-detach
  bats_run_zsh "real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"did not answer on port 39299"* ]]
}

@test "fails and launches nothing inside the sandbox" {
  export OROSHI_SANDBOX=1
  bats_run_zsh "real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Ask the user to run"*"real-web-start"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "succeeds inside the sandbox when Chrome runs" {
  export OROSHI_SANDBOX=1
  touch "$CHROME_UP"
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
}
