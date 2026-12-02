bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env CLAUDE_CODE_SESSION_ID "main-1"
  bats_disable_worktree_aware

  STATE_DIR="$BATS_TMP_DIR/state/worker"
}

# Create a worker folder with a status and a result: <main> <slug> <status>
make_worker() {
  mkdir -p "$STATE_DIR/$1/$2"
  echo "$3" >"$STATE_DIR/$1/$2/status.txt"
  echo "Result for $2" >"$STATE_DIR/$1/$2/conclusion.md"
}

@test "prints the result of each closed worker under its slug and sets it to acknowledged" {
  make_worker main-1 first closed
  make_worker main-1 second closed

  bats_run_zsh "worker-update"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## first"$'\n\n'"Result for first"$'\n\n'"## second"$'\n\n'"Result for second" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "acknowledged" ]]
  [[ "$(cat "$STATE_DIR/main-1/second/status.txt")" == "acknowledged" ]]
}

@test "prints nothing when no worker is closed" {
  make_worker main-1 first acknowledged

  bats_run_zsh "worker-update"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores open workers and leaves them open" {
  make_worker main-1 first open
  make_worker main-1 second closed

  bats_run_zsh "worker-update"
  [[ "$output" == "## second"$'\n\n'"Result for second" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "open" ]]
}

@test "prints acknowledged results again with the flag" {
  make_worker main-1 first acknowledged
  make_worker main-1 second closed

  bats_run_zsh "worker-update --acknowledged"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## first"$'\n\n'"Result for first" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "acknowledged" ]]
  [[ "$(cat "$STATE_DIR/main-1/second/status.txt")" == "closed" ]]
}

@test "never prints the same result twice without the flag" {
  make_worker main-1 first closed

  bats_run_zsh "worker-update"
  bats_run_zsh "worker-update"
  [[ "$output" == "" ]]
}

@test "ignores the workers of another session" {
  make_worker main-2 first closed

  bats_run_zsh "worker-update"
  [[ "$output" == "" ]]
  [[ "$(cat "$STATE_DIR/main-2/first/status.txt")" == "closed" ]]
}

@test "fails with an error when not in a Claude session" {
  bats_mock_env CLAUDE_CODE_SESSION_ID ""

  bats_run_zsh "worker-update"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not in a Claude session"* ]]
}

@test "says a worker closed by hand ended without a conclusion, and acknowledges it" {
  make_worker main-1 first closed
  rm "$STATE_DIR/main-1/first/conclusion.md"

  bats_run_zsh "worker-update"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## first"$'\n\n'"Ended without a conclusion: the tab was closed by hand." ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "acknowledged" ]]
}
