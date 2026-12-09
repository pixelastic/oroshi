bats_load_library 'helper'

setup() {
  bats_git_dir 'repo'
  bats_git_worktree 'fix/bug'
}

@test "returns the .git folder of the main repo for a directory inside a worktree" {
  bats_run_zsh "git-directory-commondir ${BATS_GIT_WORKTREES}repo--fix-bug"
  [[ "$status" -eq 0 ]]
  [[ "$output" == */repo/.git ]]
  [[ "$output" != *".git/worktrees/"* ]]
}

@test "returns the .git folder for a directory inside a regular repo" {
  bats_run_zsh "git-directory-commondir $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == */repo/.git ]]
}

@test "returns the common git folder when given a file path inside a worktree" {
  local testFile="${BATS_GIT_WORKTREES}repo--fix-bug/somefile.txt"
  touch "$testFile"
  bats_run_zsh "git-directory-commondir $testFile"
  [[ "$status" -eq 0 ]]
  [[ "$output" == */repo/.git ]]
}

@test "returns empty string outside any git repo" {
  bats_run_zsh "git-directory-commondir $BATS_TMP_DIR"
  [[ "$output" = "" ]]
}
