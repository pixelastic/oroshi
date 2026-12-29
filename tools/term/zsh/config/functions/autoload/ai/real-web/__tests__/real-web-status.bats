bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export REAL_WEB_CHROME_PORT=39299
}

@test "reports Chrome running with its port" {
  real-web-is-running() { return 0; }
  bats_mock real-web-is-running
  bats_run_zsh "real-web-status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Chrome runs on port 39299" ]]
}

@test "reports Chrome stopped" {
  real-web-is-running() { return 1; }
  bats_mock real-web-is-running
  bats_run_zsh "real-web-status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Chrome is stopped" ]]
}

@test "reports the requested port" {
  real-web-is-running() { [[ "$*" == "--port 39298" ]]; }
  bats_mock real-web-is-running
  bats_run_zsh "real-web-status --port 39298"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Chrome runs on port 39298" ]]
}
