bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fake projects folder: one session with a title and one message
  local projectDir="$BATS_TMP_DIR/projects/-w-worktrees-oroshi--feature"
  mkdir -p "$projectDir"
  echo '{"type":"ai-title","aiTitle":"My session"}' > "$projectDir/abc-123.jsonl"
  echo '{"requestId":"r1","timestamp":"2026-11-20T10:00:00Z","cwd":"/w/worktrees/oroshi--feature","message":{"id":"m1","usage":{"input_tokens":1,"output_tokens":2,"cache_read_input_tokens":3,"cache_creation_input_tokens":4}}}' >> "$projectDir/abc-123.jsonl"
  export CLAUDE_PROJECTS_DIR="$BATS_TMP_DIR/projects"
}

@test "builds the page from the sessions and prints its path" {
  bats_run_zsh "OROSHI_FOLDER_STATE='$BATS_TMP_DIR/state' claude-usage-report --no-open 2>/dev/null"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$BATS_TMP_DIR/state/claude-usage/usage.html" ]]
  [[ "$(<"$output")" == *'"title":"My session"'* ]]
}

@test "--path prints the path of the page without building it" {
  bats_run_zsh "OROSHI_FOLDER_STATE='$BATS_TMP_DIR/state' claude-usage-report --path"
  [[ "$output" = "$BATS_TMP_DIR/state/claude-usage/usage.html" ]]
  [[ ! -e "$output" ]]
}
