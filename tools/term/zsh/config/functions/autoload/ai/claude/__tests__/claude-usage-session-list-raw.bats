bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Real git repo with a Worktree holding two sessions, the older one first
  bats_git_dir 'repo' > /dev/null
  WORKTREE="$(bats_git_worktree 'feature')"
  local folder="$BATS_TMP_DIR/projects/${WORKTREE//[^a-zA-Z0-9]/-}"
  mkdir -p "$folder"
  echo '{"type":"ai-title","aiTitle":"Older session"}' > "$folder/old-1.jsonl"
  echo '{"type":"ai-title","aiTitle":"Newer session"}' > "$folder/new-2.jsonl"
  touch --date '2026-01-02 10:00' "$folder/old-1.jsonl"
  touch --date '2026-03-04 15:30' "$folder/new-2.jsonl"
  export CLAUDE_PROJECTS_DIR="$BATS_TMP_DIR/projects"
}

@test "starts with the all sessions line" {
  bats_run_zsh "claude-usage-session-list-raw '$WORKTREE'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "all▮All sessions▮" ]]
}

@test "prints one line per session with title and date, newest first" {
  bats_run_zsh "claude-usage-session-list-raw '$WORKTREE'"
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "${lines[1]}" = "new-2▮Newer session▮2026-03-04 15:30" ]]
  [[ "${lines[2]}" = "old-1▮Older session▮2026-01-02 10:00" ]]
}

@test "defaults to the Worktree of the current directory" {
  bats_run_zsh "cd '$WORKTREE' && claude-usage-session-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "${lines[1]}" = "new-2▮"* ]]
}

@test "fails with an error on a path that is not a Worktree" {
  bats_run_zsh "claude-usage-session-list-raw '$BATS_TMP_DIR' 2>&1"
  [[ "$status" -ne 0 ]]
  [[ "$output" = "Not a worktree: $BATS_TMP_DIR" ]]
}
