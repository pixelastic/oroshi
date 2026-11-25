bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Real git repo with a Worktree holding one session
  bats_git_dir 'repo' > /dev/null
  WORKTREE="$(bats_git_worktree 'feature')"
  local folder="$BATS_TMP_DIR/projects/${WORKTREE//[^a-zA-Z0-9]/-}"
  mkdir -p "$folder"
  echo '{"type":"ai-title","aiTitle":"My session"}' > "$folder/abc-123.jsonl"
  echo '{"requestId":"r1","message":{"id":"m1","usage":{"input_tokens":1,"output_tokens":2,"cache_read_input_tokens":3,"cache_creation_input_tokens":4}}}' >> "$folder/abc-123.jsonl"
  export CLAUDE_PROJECTS_DIR="$BATS_TMP_DIR/projects"
}

@test "--source: prints colored lines whose first field is the id" {
  bats_run_zsh "cd '$WORKTREE' && fzf-claude-sessions --source"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "all▮"*$'\e['* ]]
  [[ "${lines[1]}" = "abc-123▮"*$'\e['*"My session"* ]]
}

@test "--options: prints the fzf options of the browser" {
  bats_run_zsh "fzf-claude-sessions --options"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"--with-nth=2"* ]]
  [[ "$output" == *"--preview=bin-zsh fzf-claude-sessions --preview {1}"* ]]
  [[ "$output" == *"--ansi"* ]]
}

@test "--preview: a session prints the summary table of that session" {
  bats_run_zsh "FORCE_COLOR=1 claude-usage-summary session abc-123"
  local expected="$output"
  bats_run_zsh "cd '$WORKTREE' && fzf-claude-sessions --preview abc-123"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$expected" ]]
  [[ "$output" == *"cacheWrite"* ]]
}

@test "--preview: all sessions prints the summary table of the Worktree" {
  bats_run_zsh "FORCE_COLOR=1 claude-usage-summary worktree '$WORKTREE'"
  local expected="$output"
  bats_run_zsh "cd '$WORKTREE' && fzf-claude-sessions --preview all"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$expected" ]]
}

@test "--preview: has no tool breakdown" {
  bats_run_zsh "cd '$WORKTREE' && fzf-claude-sessions --preview abc-123"
  [[ "$output" != *"tools"* ]]
}
