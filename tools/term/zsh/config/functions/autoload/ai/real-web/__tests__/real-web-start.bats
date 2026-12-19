bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"

  # Chrome runs while the file exists. Any process start is logged.
  export CHROME_UP="$BATS_TMP_DIR/chrome-up"
  real-web-chrome-is-running() { [[ -f "$CHROME_UP" ]]; }
  process-detach() { print -r -- "process-detach $*" >>"$CALLS"; }
  dev-browser() { print -r -- "dev-browser $*" >>"$CALLS"; }
  bats_mock real-web-chrome-is-running process-detach dev-browser
}

@test "succeeds silently when Chrome runs" {
  touch "$CHROME_UP"
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "fails and names real-web-chrome-start when Chrome is absent" {
  bats_run_zsh "real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Chrome does not run"* ]]
  [[ "$output" == *"real-web-chrome-start"* ]]
}

@test "starts nothing when Chrome is absent" {
  bats_run_zsh "real-web-start"
  [[ ! -f "$CALLS" ]]
}
