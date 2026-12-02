bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env CLAUDE_CODE_SESSION_ID "main-1"
  bats_disable_worktree_aware

  STATE_DIR="$BATS_TMP_DIR/state/tangent"
}

# Create a tangent folder with a status and a conclusion: <main> <slug> <status>
make_tangent() {
  mkdir -p "$STATE_DIR/$1/$2"
  echo "$3" >"$STATE_DIR/$1/$2/status.txt"
  echo "Decision for $2" >"$STATE_DIR/$1/$2/conclusion.md"
}

@test "prints the conclusion paths of closed tangents and sets them to acknowledged" {
  make_tangent main-1 first closed
  make_tangent main-1 second closed

  bats_run_zsh "tangent-update"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$STATE_DIR/main-1/first/conclusion.md"$'\n'"$STATE_DIR/main-1/second/conclusion.md" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "acknowledged" ]]
  [[ "$(cat "$STATE_DIR/main-1/second/status.txt")" == "acknowledged" ]]
}

@test "keeps the brief and the conclusion on disk" {
  make_tangent main-1 first closed
  echo "Question" >"$STATE_DIR/main-1/first/brief.md"

  bats_run_zsh "tangent-update"
  [[ "$(cat "$STATE_DIR/main-1/first/brief.md")" == "Question" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/conclusion.md")" == "Decision for first" ]]
}

@test "prints nothing and changes nothing when no tangent is closed" {
  make_tangent main-1 first open
  make_tangent main-1 second acknowledged

  bats_run_zsh "tangent-update"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "open" ]]
  [[ "$(cat "$STATE_DIR/main-1/second/status.txt")" == "acknowledged" ]]
}

@test "prints nothing a second time" {
  make_tangent main-1 first closed

  bats_run_zsh "tangent-update"
  bats_run_zsh "tangent-update"
  [[ "$output" == "" ]]
}

@test "lists acknowledged tangents again with the flag" {
  make_tangent main-1 first acknowledged
  make_tangent main-1 second closed

  bats_run_zsh "tangent-update --acknowledged"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$STATE_DIR/main-1/first/conclusion.md" ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "acknowledged" ]]
  [[ "$(cat "$STATE_DIR/main-1/second/status.txt")" == "closed" ]]
}

@test "ignores the tangents of another session" {
  make_tangent main-2 first closed

  bats_run_zsh "tangent-update"
  [[ "$output" == "" ]]
  [[ "$(cat "$STATE_DIR/main-2/first/status.txt")" == "closed" ]]
}

@test "fails with an error when not in a Claude session" {
  bats_mock_env CLAUDE_CODE_SESSION_ID ""

  bats_run_zsh "tangent-update"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not in a Claude session"* ]]
}

@test "says a tangent closed by hand ended without a conclusion, and acknowledges it" {
  make_tangent main-1 first closed
  rm "$STATE_DIR/main-1/first/conclusion.md"

  bats_run_zsh "tangent-update"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "first: ended without a conclusion, the tab was closed by hand." ]]
  [[ "$(cat "$STATE_DIR/main-1/first/status.txt")" == "acknowledged" ]]
}
