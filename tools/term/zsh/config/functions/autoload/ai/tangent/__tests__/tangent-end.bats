bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env CLAUDE_CODE_SESSION_ID "tangent-a"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export DIRECTORY="$BATS_TMP_DIR/state/tangent/main-1/cache-question"
  mkdir -p "$DIRECTORY"
  touch "$DIRECTORY/session-tangent-a"
  echo "open" >"$DIRECTORY/status.txt"
  echo "42" >"$DIRECTORY/window.txt"
  echo "Decision: cache it." >"$DIRECTORY/conclusion.md"

  # The queue and Claude stop log their calls, in order, and never reach the real ones
  zsh-queue-write() { echo "queue: $1" >>"$CALLS"; }
  claude-stop() { echo "stop" >>"$CALLS"; }
  bats_mock zsh-queue-write claude-stop

  # Fixed samples of the main window text. Claude Code prints its prompt as "❯" plus a no-break space.
  export EMPTY_PROMPT=$'Done. The cache is wired.\n\n────────────────\n❯ \n────────────────\n  oroshi · sonnet'
  export HALF_TYPED_PROMPT=$'Done. The cache is wired.\n\n────────────────\n❯ also check the ttl\n────────────────\n  oroshi · sonnet'
  export PERMISSION_PROMPT=$'Bash command\n\n  rm -rf build\n\nDo you want to proceed?\n❯ 1. Yes\n  2. No\n\nEsc to cancel'
}

@test "finds its folder from its session id and sets the status to closed" {
  bats_run_zsh "tangent-end"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "closed" ]]
}

@test "leaves the other tangents untouched" {
  mkdir -p "$BATS_TMP_DIR/state/tangent/main-1/naming"
  touch "$BATS_TMP_DIR/state/tangent/main-1/naming/session-tangent-b"
  echo "open" >"$BATS_TMP_DIR/state/tangent/main-1/naming/status.txt"

  bats_run_zsh "tangent-end"
  [[ "$(cat "$BATS_TMP_DIR/state/tangent/main-1/naming/status.txt")" == "open" ]]
}

@test "refuses to end when conclusion.md is missing" {
  rm "$DIRECTORY/conclusion.md"

  bats_run_zsh "tangent-end"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"conclusion"* ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "open" ]]
  [[ ! -f "$CALLS" ]]
}

@test "refuses to end when conclusion.md is empty" {
  : >"$DIRECTORY/conclusion.md"

  bats_run_zsh "tangent-end"
  [[ "$status" -ne 0 ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "open" ]]
  [[ ! -f "$CALLS" ]]
}

@test "fails with an error when no tangent matches its session id" {
  bats_mock_env CLAUDE_CODE_SESSION_ID "unknown"

  bats_run_zsh "tangent-end"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"tangent not found"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "queues tangent-close-tab, then stops Claude, in that order" {
  bats_run_zsh "tangent-end"
  [[ "$(cat "$CALLS")" == $'queue: tangent-close-tab main-1/cache-question\nstop' ]]
}

@test "sets closed before it queues the close" {
  zsh-queue-write() { cat "$DIRECTORY/status.txt" >>"$CALLS"; }
  bats_mock zsh-queue-write

  bats_run_zsh "tangent-end"
  [[ "$(head -n 1 "$CALLS")" == "closed" ]]
}

# Fake main window: window 42 shows $MAIN_TEXT, and only sent text is logged
fakeMainWindow() {
  export MAIN_TEXT="$1"
  kitty-window-text() { print -r -- "$MAIN_TEXT"; }
  kitty-window-send-text() { print -r -- "send $*" >>"$CALLS"; }
  sleep() { :; }
  bats_mock kitty-window-text kitty-window-send-text sleep
}

@test "sends /tangent-update to the main window when its prompt is empty" {
  fakeMainWindow "$EMPTY_PROMPT"

  bats_run_zsh "tangent-end"
  [[ "$status" -eq 0 ]]
  [[ "$(head -n 2 "$CALLS")" == $'send 42 /tangent-update\nsend 42 \\r' ]]
}

@test "sends the update before it queues the close" {
  fakeMainWindow "$EMPTY_PROMPT"

  bats_run_zsh "tangent-end"
  [[ "$(cat "$CALLS")" == $'send 42 /tangent-update\nsend 42 \\r\nqueue: tangent-close-tab main-1/cache-question\nstop' ]]
}

@test "sends nothing when the main window shows a permission prompt" {
  fakeMainWindow "$PERMISSION_PROMPT"

  bats_run_zsh "tangent-end"
  [[ "$(cat "$CALLS")" == $'queue: tangent-close-tab main-1/cache-question\nstop' ]]
}

@test "sends /tangent-update when the main window shows a half-typed message" {
  fakeMainWindow "$HALF_TYPED_PROMPT"

  bats_run_zsh "tangent-end"
  [[ "$(head -n 2 "$CALLS")" == $'send 42 /tangent-update\nsend 42 \\r' ]]
}

@test "sends nothing and still concludes when the main window is gone" {
  kitty-window-text() { return 1; }
  bats_mock kitty-window-text

  bats_run_zsh "tangent-end"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "closed" ]]
  [[ "$(cat "$CALLS")" == $'queue: tangent-close-tab main-1/cache-question\nstop' ]]
}

@test "sends nothing and still concludes when window.txt is missing" {
  fakeMainWindow "$EMPTY_PROMPT"
  rm "$DIRECTORY/window.txt"

  bats_run_zsh "tangent-end"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == $'queue: tangent-close-tab main-1/cache-question\nstop' ]]
}
