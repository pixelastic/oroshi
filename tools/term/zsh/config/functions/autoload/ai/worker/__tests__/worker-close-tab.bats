bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env KITTY_WINDOW_ID "77"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export DIRECTORY="$BATS_TMP_DIR/state/worker/main-1/cache-question"
  mkdir -p "$DIRECTORY"
  touch "$DIRECTORY/session-worker-a"
  echo "42" >"$DIRECTORY/window.txt"

  # Fake Kitty: windows 42 (main) and 77 (worker) exist, and every call is logged in order
  kitty-window-list-raw() { printf '42▮1▮main▮\n77▮2▮worker▮worker=1\n'; }
  kitty-window-focus() { echo "focus $1" >>"$CALLS"; }
  kitty-window-tab-id() { echo "2"; }
  kitty-remote() { echo "remote $*" >>"$CALLS"; }
  bats_mock kitty-window-list-raw kitty-window-focus kitty-window-tab-id kitty-remote
}

@test "focuses the main window before it closes its own tab" {
  bats_run_zsh "worker-close-tab main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == $'focus 42\nremote close-tab --match id:2' ]]
}

@test "closes its own tab without error when the main window is gone" {
  kitty-window-list-raw() { printf '77▮2▮worker▮worker=1\n'; }
  bats_mock kitty-window-list-raw

  bats_run_zsh "worker-close-tab main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "remote close-tab --match id:2" ]]
}

@test "closes its own tab when window.txt is missing" {
  rm "$DIRECTORY/window.txt"

  bats_run_zsh "worker-close-tab main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "remote close-tab --match id:2" ]]
}

@test "does not mistake a window id that only starts with the same digits" {
  echo "4" >"$DIRECTORY/window.txt"

  bats_run_zsh "worker-close-tab main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "remote close-tab --match id:2" ]]
}

@test "closes its own tab without focus when called with no worker id" {
  bats_run_zsh "worker-close-tab"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "remote close-tab --match id:2" ]]
}

@test "closes its own tab without focus when the worker folder is unknown" {
  bats_run_zsh "worker-close-tab main-1/unknown"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "remote close-tab --match id:2" ]]
}

@test "keeps its tab open when the tab is not a worker tab" {
  kitty-window-list-raw() { printf '42▮1▮main▮\n77▮2▮main▮\n'; }
  bats_mock kitty-window-list-raw
  bats_run_zsh "worker-close-tab main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "focus 42" ]]
}
