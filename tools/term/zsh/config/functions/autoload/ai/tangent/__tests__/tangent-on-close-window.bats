bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export DIRECTORY="$BATS_TMP_DIR/state/tangent/main-1/cache-question"
  mkdir -p "$DIRECTORY"
  echo "open" >"$DIRECTORY/status.txt"
  echo "42" >"$DIRECTORY/window.txt"

  export EMPTY_PROMPT=$'Done.\n\n────────────────\n❯ \n────────────────\n  oroshi · sonnet'
  kitty-window-text() { print -r -- "$EMPTY_PROMPT"; }
  kitty-window-send-text() { print -r -- "send $*" >>"$CALLS"; }
  sleep() { :; }
  bats_mock kitty-window-text kitty-window-send-text sleep
}

@test "sets an open tangent to closed, with no conclusion" {
  bats_run_zsh "tangent-on-close-window main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "closed" ]]
  [[ ! -e "$DIRECTORY/conclusion.md" ]]
}

@test "sends /tangent-update to the main window" {
  bats_run_zsh "tangent-on-close-window main-1/cache-question"
  [[ "$(cat "$CALLS")" == $'send 42 /tangent-update\nsend 42 \\r' ]]
}

@test "sends nothing when the main window is gone, but still closes" {
  kitty-window-text() { return 1; }
  bats_mock kitty-window-text

  bats_run_zsh "tangent-on-close-window main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "closed" ]]
  [[ ! -f "$CALLS" ]]
}

@test "does nothing when the tangent already ended" {
  echo "closed" >"$DIRECTORY/status.txt"

  bats_run_zsh "tangent-on-close-window main-1/cache-question"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$CALLS" ]]
}

@test "does nothing when the tangent was already acknowledged" {
  echo "acknowledged" >"$DIRECTORY/status.txt"

  bats_run_zsh "tangent-on-close-window main-1/cache-question"
  [[ "$(cat "$DIRECTORY/status.txt")" == "acknowledged" ]]
  [[ ! -f "$CALLS" ]]
}

@test "does nothing for an unknown tangent" {
  bats_run_zsh "tangent-on-close-window main-1/unknown"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/state/tangent/main-1/unknown" ]]
}
