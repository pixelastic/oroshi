bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  # The fixed port is overridden, so a test never meets the Chrome of the user
  export REAL_WEB_CHROME_PORT=39299
  export CALLS="$BATS_TMP_DIR/calls"

  # Chrome answers curl while the file exists. No fake server runs.
  export CHROME_UP="$BATS_TMP_DIR/chrome-up"
  curl() {
    print -r -- "curl $*" >>"$CALLS"
    [[ -f "$CHROME_UP" ]]
  }
  bats_mock curl
}

@test "succeeds when something answers on the port" {
  touch "$CHROME_UP"
  bats_run_zsh "real-web-is-running"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"http://127.0.0.1:39299/json/version"* ]]
}

@test "fails when nothing answers on the port" {
  bats_run_zsh "real-web-is-running"
  [[ "$status" -eq 1 ]]
}

@test "probes the requested port" {
  touch "$CHROME_UP"
  bats_run_zsh "real-web-is-running --port 39298"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"http://127.0.0.1:39298/json/version"* ]]
}
