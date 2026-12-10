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
  [[ "${lines[0]}" = "up▮"* ]]
  [[ "${lines[1]}" = "all▮"*$'\e['* ]]
  [[ "${lines[2]}" = "abc-123▮"*$'\e['*"My session"* ]]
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

# Git Repo Main with its own session, next to the Worktree of setup()
setup_project() {
  MAIN="$BATS_GIT_DIR"
  local mainFolder="$BATS_TMP_DIR/projects/${MAIN//[^a-zA-Z0-9]/-}"
  mkdir -p "$mainFolder"
  echo '{"type":"ai-title","aiTitle":"Main session"}' > "$mainFolder/main-1.jsonl"
}

@test "--source: opens on the Worktrees level in the Git Repo Main" {
  setup_project
  bats_run_zsh "cd '$MAIN' && fzf-claude-sessions --source"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "up▮"* ]]
  [[ "${lines[1]}" = "all▮"*$'\e['*"Whole project"* ]]
  [[ "${lines[2]}" = "$MAIN▮"*"repo"* ]]
  [[ "${lines[3]}" = "$WORKTREE▮"*"repo--feature"*"1"* ]]
}

@test "--source: lists the sessions of the given Worktree" {
  setup_project
  bats_run_zsh "cd '$MAIN' && fzf-claude-sessions --source --level sessions --scope '$WORKTREE'"
  [[ "${lines[2]}" = "abc-123▮"*"My session"* ]]
}

@test "--preview: a Worktree prints the summary table of that Worktree" {
  setup_project
  bats_run_zsh "FORCE_COLOR=1 claude-usage-summary worktree '$WORKTREE'"
  local expected="$output"
  bats_run_zsh "cd '$MAIN' && fzf-claude-sessions --preview '$WORKTREE'"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$expected" ]]
}

@test "--preview: whole project prints the summary table of the project" {
  setup_project
  bats_run_zsh "FORCE_COLOR=1 OROSHI_FOLDER_WORKTREES='$(dirname "$WORKTREE")' claude-usage-summary project repo"
  local expected="$output"
  bats_run_zsh "cd '$MAIN' && OROSHI_FOLDER_WORKTREES='$(dirname "$WORKTREE")' fzf-claude-sessions --preview all"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$expected" ]]
}

@test "--preview: all sessions of a given Worktree prints that Worktree" {
  setup_project
  bats_run_zsh "FORCE_COLOR=1 claude-usage-summary worktree '$WORKTREE'"
  local expected="$output"
  bats_run_zsh "cd '$MAIN' && fzf-claude-sessions --preview all --level sessions --scope '$WORKTREE'"
  [[ "$output" = "$expected" ]]
}

# Registers the Git Repo Main as the project "repo", next to a project with no
# sessions, and points the Worktrees store to the folder of the Worktree
setup_projects() {
  setup_project
  PROJECTS_COMMAND="projects-load-definitions() { typeset -gA PROJECTS; PROJECTS[repo:path]='$MAIN'; PROJECTS[empty:path]='$BATS_TMP_DIR/empty'; }; OROSHI_FOLDER_WORKTREES='$(dirname "$WORKTREE")'"
}

@test "--source: opens on the projects level outside a repo" {
  setup_projects
  bats_run_zsh "cd '$BATS_TMP_DIR' && $PROJECTS_COMMAND; fzf-claude-sessions --source"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" = "repo▮"*$'\e['*"repo"*"1 sessions"* ]]
}

@test "--source: lists the projects when asked for the projects level" {
  setup_projects
  bats_run_zsh "cd '$MAIN' && $PROJECTS_COMMAND; fzf-claude-sessions --source --level projects"
  [[ "${lines[0]}" = "repo▮"*"repo"*"1 sessions"* ]]
}

@test "--preview: a project prints the summary table of that project" {
  setup_projects
  bats_run_zsh "FORCE_COLOR=1 OROSHI_FOLDER_WORKTREES='$(dirname "$WORKTREE")' claude-usage-summary project repo"
  local expected="$output"
  bats_run_zsh "cd '$BATS_TMP_DIR' && OROSHI_FOLDER_WORKTREES='$(dirname "$WORKTREE")' fzf-claude-sessions --preview repo --level projects"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$expected" ]]
  [[ "$output" == *"cacheWrite"* ]]
}

@test "--source: the Worktrees level starts with a line going up to the projects" {
  setup_project
  bats_run_zsh "cd '$MAIN' && fzf-claude-sessions --source --level worktrees --scope '$MAIN'"
  [[ "${lines[0]}" = "up▮"*".. Projects"* ]]
}

@test "--source: the sessions level starts with a line going up to the Worktrees" {
  bats_run_zsh "cd '$WORKTREE' && fzf-claude-sessions --source"
  [[ "${lines[0]}" = "up▮"*".. Worktrees"* ]]
}

@test "--source: the projects level is the top level, so it has no line going up" {
  bats_run_zsh "fzf-claude-sessions --source --level projects"
  [[ "$output" != *".. "* ]]
}

@test "--preview: the line going up prints nothing" {
  bats_run_zsh "fzf-claude-sessions --preview up --level sessions --scope '$WORKTREE'"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}
