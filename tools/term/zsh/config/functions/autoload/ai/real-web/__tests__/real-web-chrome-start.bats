bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export REAL_WEB_CHROME_PORT=39299
  export REAL_WEB_CHROME_ATTEMPTS=5
  export CALLS="$BATS_TMP_DIR/calls"

  # Chrome answers the port once the detached launch happened. A sandbox forbids listening on a port, so no fake server runs.
  export CHROME_UP="$BATS_TMP_DIR/chrome-up"
  curl() { [[ -f "$CHROME_UP" ]]; }
  process-detach() {
    print -r -- "$*" >>"$CALLS"
    touch "$CHROME_UP"
  }
  bats_mock curl process-detach
}

@test "starts Chrome through the dev-browser with the launcher, and waits for the port" {
  bats_run_zsh "real-web-chrome-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "dev-browser chrome --port 39299 --chrome "*"/tools/ai/dev-browser/chrome" ]]
}

@test "waits until the port answers" {
  # Chrome answers on the third probe only
  curl() {
    print -r -- probe >>"$BATS_TMP_DIR/probes"
    [[ "$(wc --lines <"$BATS_TMP_DIR/probes")" -ge 3 ]]
  }
  bats_mock curl
  bats_run_zsh "real-web-chrome-start"
  [[ "$status" -eq 0 ]]
}

@test "starts Chrome once when called twice" {
  bats_run_zsh "real-web-chrome-start; real-web-chrome-start"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$CALLS")" -eq 1 ]]
}

@test "fails with a clear message when the port never answers" {
  process-detach() { print -r -- "$*" >>"$CALLS"; }
  bats_mock process-detach
  bats_run_zsh "real-web-chrome-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"did not answer on port 39299"* ]]
}
