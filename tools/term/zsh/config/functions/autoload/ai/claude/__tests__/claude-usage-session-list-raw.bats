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
  bats_run_zsh "claude-usage-session-list-raw sessions '$WORKTREE'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "all▮All sessions▮" ]]
}

@test "prints one line per session with title and date, newest first" {
  bats_run_zsh "claude-usage-session-list-raw sessions '$WORKTREE'"
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "${lines[1]}" = "new-2▮Newer session▮2026-03-04 15:30" ]]
  [[ "${lines[2]}" = "old-1▮Older session▮2026-01-02 10:00" ]]
}

@test "defaults to the Worktree of the current directory" {
  bats_run_zsh "cd '$WORKTREE' && claude-usage-session-list-raw sessions"
  [[ "$status" -eq 0 ]]
  [[ "${lines[1]}" = "new-2▮"* ]]
}

@test "fails with an error on a path that is not a Worktree" {
  bats_run_zsh "claude-usage-session-list-raw sessions '$BATS_TMP_DIR' 2>&1"
  [[ "$status" -ne 0 ]]
  [[ "$output" = "Not a worktree: $BATS_TMP_DIR" ]]
}

# Git Repo Main with two Worktrees: one holds a session, one holds none
setup_project() {
  mkdir -p "$BATS_TMP_DIR/projects"
  EMPTY_WORKTREE="$(bats_git_worktree 'empty')"
  MAIN="$BATS_GIT_DIR"
  local mainFolder="$BATS_TMP_DIR/projects/${MAIN//[^a-zA-Z0-9]/-}"
  mkdir -p "$mainFolder"
  echo '{"type":"ai-title","aiTitle":"Main session"}' > "$mainFolder/main-1.jsonl"
}

@test "worktrees: starts with the whole project line" {
  setup_project
  bats_run_zsh "claude-usage-session-list-raw worktrees '$MAIN'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "all▮Whole project▮" ]]
}

@test "worktrees: prints each Worktree with its path, name and session count" {
  setup_project
  bats_run_zsh "claude-usage-session-list-raw worktrees '$MAIN'"
  [[ "${#lines[@]}" -eq 4 ]]
  [[ "${lines[1]}" = "$MAIN▮repo▮1" ]]
  [[ "${lines[2]}" = "$EMPTY_WORKTREE▮repo--empty▮0" ]]
  [[ "${lines[3]}" = "$WORKTREE▮repo--feature▮2" ]]
}

@test "worktrees: resolves the project from a Worktree path" {
  setup_project
  bats_run_zsh "claude-usage-session-list-raw worktrees '$WORKTREE'"
  [[ "${lines[1]}" = "$MAIN▮repo▮1" ]]
}

@test "an unknown level fails with the usage" {
  bats_run_zsh "claude-usage-session-list-raw galaxy 2>&1"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

# Registers the Git Repo Main as the project "repo", next to a project with no
# sessions. The registry is read by the helper itself, so the mock reaches it.
# The Worktrees store is the folder holding the Worktree of setup()
setup_projects() {
  setup_project
  PROJECTS_COMMAND="projects-load-definitions() { typeset -gA PROJECTS; PROJECTS[repo:path]='$MAIN'; PROJECTS[empty:path]='$BATS_TMP_DIR/empty'; }; OROSHI_FOLDER_WORKTREES='$(dirname "$WORKTREE")'"
}

@test "projects: prints each project that has sessions, with its name and session count" {
  setup_projects
  bats_run_zsh "$PROJECTS_COMMAND; claude-usage-session-list-raw projects"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" = "repo▮repo▮2" ]]
}

@test "projects: works outside a repo" {
  setup_projects
  bats_run_zsh "cd '$BATS_TMP_DIR' && $PROJECTS_COMMAND; claude-usage-session-list-raw projects"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "repo▮repo▮2" ]]
}
