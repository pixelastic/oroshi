bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env CLAUDE_CODE_SESSION_ID "tangent-a"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export DIRECTORY="$BATS_TMP_DIR/state/tangent/main-1/cache-question"
  mkdir -p "$DIRECTORY"
  echo "tangent-a" >"$DIRECTORY/session.txt"
  echo "open" >"$DIRECTORY/status.txt"
  echo "Decision: cache it." >"$DIRECTORY/conclusion.md"

  # The queue and Claude stop log their calls, in order, and never reach the real ones
  zsh-queue-write() { echo "queue: $1" >>"$CALLS"; }
  claude-stop() { echo "stop" >>"$CALLS"; }
  bats_mock zsh-queue-write claude-stop
}

@test "finds its folder from its session id and sets the status to closed" {
  bats_run_zsh "tangent-end"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$DIRECTORY/status.txt")" == "closed" ]]
}

@test "leaves the other tangents untouched" {
  mkdir -p "$BATS_TMP_DIR/state/tangent/main-1/naming"
  echo "tangent-b" >"$BATS_TMP_DIR/state/tangent/main-1/naming/session.txt"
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
  [[ "$(cat "$CALLS")" == $'queue: tangent-close-tab\nstop' ]]
}

@test "sets closed before it queues the close" {
  zsh-queue-write() { cat "$DIRECTORY/status.txt" >>"$CALLS"; }
  bats_mock zsh-queue-write

  bats_run_zsh "tangent-end"
  [[ "$(head -n 1 "$CALLS")" == "closed" ]]
}
