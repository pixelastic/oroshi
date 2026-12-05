bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env CLAUDE_CODE_SESSION_ID "main-1"
  bats_disable_worktree_aware

  STATE_DIR="$BATS_TMP_DIR/state/worker/main-1"
  printf 'Should we cache the list?\n' >"$BATS_TMP_DIR/cache-question.md"
  printf 'Which name wins?\n' >"$BATS_TMP_DIR/naming.md"

  # Fake Kitty: the main window is 42, and the tab call is logged
  kitty-window-current-id() { echo "42"; }
  kitty-tab-create() { echo "$*" >>"$BATS_TMP_DIR/tab-calls"; }
  bats_mock kitty-window-current-id kitty-tab-create
}

@test "writes the brief in the folder of the main session" {
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"Should we cache the list?"* ]]
}

@test "tells the worker to create the session marker first" {
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"touch $STATE_DIR/cache-question/session-\$CLAUDE_CODE_SESSION_ID"* ]]
}

@test "writes status.txt as open" {
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/status.txt")" == "open" ]]
}

@test "writes the main window id in window.txt" {
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/window.txt")" == "42" ]]
}

@test "opens a tab in the current directory, running Claude on the brief" {
  bats_run_zsh "cd $BATS_TMP_DIR && worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" == *"--cwd $BATS_TMP_DIR"* ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" == *"kitty-helper-claude-start @$STATE_DIR/cache-question/brief.md"* ]]
}

@test "fails with an error when the brief is empty" {
  bats_run_zsh "worker-start empty < /dev/null"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"brief required on stdin"* ]]
  [[ ! -f "$BATS_TMP_DIR/tab-calls" ]]
}

@test "fails with an error when no slug is given" {
  bats_run_zsh "worker-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"slug required"* ]]
}

@test "keeps two workers of one session in separate folders" {
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  bats_run_zsh "worker-start naming < $BATS_TMP_DIR/naming.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"Should we cache the list?"* ]]
  [[ "$(cat "$STATE_DIR/naming/brief.md")" == *"Which name wins?"* ]]
  [[ "$(cat "$STATE_DIR/naming/status.txt")" == "open" ]]
}

@test "keeps two workers with the same brief name in separate folders" {
  mkdir -p "$BATS_TMP_DIR/other"
  printf 'Another question\n' >"$BATS_TMP_DIR/other/cache-question.md"
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/other/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question/brief.md")" == *"Should we cache the list?"* ]]
  [[ "$(find "$STATE_DIR" -name brief.md | wc -l)" -eq 2 ]]
}

@test "marks the tab with the worker flag" {
  bats_run_zsh "cd $BATS_TMP_DIR && worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" == *"--worker=main-1/cache-question"* ]]
  [[ "$(cat "$BATS_TMP_DIR/tab-calls")" != *"--watcher"* ]]
}

@test "adds a numeric suffix when the slug is taken" {
  mkdir -p "$BATS_TMP_DIR/other"
  printf 'Another task\n' >"$BATS_TMP_DIR/other/cache-question.md"
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/other/cache-question.md"
  [[ "$(cat "$STATE_DIR/cache-question-2/brief.md")" == *"Another task"* ]]
}

@test "prints the tab slug" {
  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$output" == "Worker opened in tab \`cache-question\`" ]]
}

@test "fails with an error outside a Claude session" {
  bats_mock_env CLAUDE_CODE_SESSION_ID ""

  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not in a Claude session"* ]]
  [[ ! -f "$BATS_TMP_DIR/tab-calls" ]]
}

@test "OS Window without focus: exits 0 and prints the success message" {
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

  bats_run_zsh "worker-start cache-question < $BATS_TMP_DIR/cache-question.md"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Worker opened in tab \`cache-question\`" ]]
  run ! grep -q -- "--match id:$" "$BATS_TMP_DIR/kitty-calls"
}
