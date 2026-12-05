bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env CLAUDE_CODE_SESSION_ID "main-1"
  bats_disable_worktree_aware

  STATE_DIR="$BATS_TMP_DIR/state/tangent/main-1"
  printf 'Should we cache the list?\n' >"$BATS_TMP_DIR/cache-question.md"
  printf 'Which name wins?\n' >"$BATS_TMP_DIR/naming.md"

  # Fake Kitty: the main window is 42, and the tab call is logged
  kitty-window-current-id() { echo "42"; }
  kitty-tab-create() { echo "$*" >>"$BATS_TMP_DIR/tab-calls"; }
  git-worktree-create() { echo "$*" >>"$BATS_TMP_DIR/worktree-calls"; }
  bats_mock kitty-window-current-id kitty-tab-create git-worktree-create
}

@test "writes the brief in the folder of the main session" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"Should we cache the list?"* ]]
}

@test "tells the tangent to create the session marker first" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"touch $STATE_DIR/cache-question/session-\$CLAUDE_CODE_SESSION_ID"* ]]
}

@test "does not mention session.txt in the brief" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" != *"session.txt"* ]]
}

@test "writes status.txt as open" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/status.txt")" == "open" ]]
}

@test "writes the main window id in window.txt" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/window.txt")" == "42" ]]
}

@test "opens a tab in the current directory, running Claude on the brief" {
  bats_run_zsh "cd $BATS_TMP_DIR && tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" == *"--cwd $BATS_TMP_DIR"* ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" == *"kitty-helper-claude-start @$STATE_DIR/cache-question/brief.md"* ]]
}

@test "creates no worktree" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ ! -f "$BATS_TMP_DIR/worktree-calls" ]]
}

@test "fails with an error when the brief file is missing" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/missing.md"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"brief not found"* ]]
  [[ ! -f "$BATS_TMP_DIR/tab-calls" ]]
}

@test "fails with an error when no brief is given" {
  bats_run_zsh "tangent-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"brief required"* ]]
}

@test "keeps two tangents of one session in separate folders" {
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  bats_run_zsh "tangent-start $BATS_TMP_DIR/naming.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"Should we cache the list?"* ]]
  [[ "$(cat "$STATE_DIR/naming/brief.md")" == *"Which name wins?"* ]]
  [[ "$(cat "$STATE_DIR/naming/status.txt")" == "open" ]]
}

@test "keeps two tangents with the same brief name in separate folders" {
  mkdir -p "$BATS_TMP_DIR/other"
  printf 'Another question\n' >"$BATS_TMP_DIR/other/cache-question.md"
  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  bats_run_zsh "tangent-start $BATS_TMP_DIR/other/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"Should we cache the list?"* ]]
  [[ "$(find "$STATE_DIR" -name brief.md | wc -l)" -eq 2 ]]
}

@test "marks the tab with the tangent flag" {
  bats_run_zsh "cd $BATS_TMP_DIR && tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" == *"--tangent=main-1/cache-question"* ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" != *"--watcher"* ]]
}

@test "OS Window without focus: exits 0" {
  jo -a "$(jo -p id=1 is_active=true is_focused=false windows="$(jo -a "$(jo id=5)")")" \
    | jq --compact-output '[{tabs: .}]' >"$BATS_TMP_DIR/ls.json"
  # Like Kitty, fail when a tab expression matches nothing
  kitty-remote() {
    [[ "$1" == "ls" ]] && { cat "$BATS_TMP_DIR/ls.json"; return 0; }
    echo "$*" >>"$BATS_TMP_DIR/kitty-calls"
    [[ "$*" == *"--match id:" ]] && return 1
    return 0
  }
  bats_mock kitty-remote
  bats_mock_env KITTY_WINDOW_ID 5
  bats_unmock kitty-tab-create

  bats_run_zsh "tangent-start $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  run ! grep -q -- "--match id:$" "$BATS_TMP_DIR/kitty-calls"
}
