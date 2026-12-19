bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export REAL_WEB_CHROME_PORT=39299
}

@test "reports Chrome running with its port" {
  real-web-chrome-is-running() { return 0; }
  bats_mock real-web-chrome-is-running
  bats_run_zsh "real-web-chrome-status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Chrome runs on port 39299" ]]
}

@test "reports Chrome stopped" {
  real-web-chrome-is-running() { return 1; }
  bats_mock real-web-chrome-is-running
  bats_run_zsh "real-web-chrome-status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Chrome is stopped" ]]
}
