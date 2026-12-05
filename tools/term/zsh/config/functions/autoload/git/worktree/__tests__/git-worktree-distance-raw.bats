bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
  CURRENT="$BATS_TEST_DIRNAME/../git-worktree-distance-raw"
  bats_git_worktree 'fix/bug'
  bats_disable_worktree_aware
}

@test "outputs 0▮0 for branch with no divergence from main" {
  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && source $CURRENT --branch fix/bug"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "0▮0" ]]
}

@test "outputs correct ahead count when branch has commits not in main" {
  cd "${BATS_GIT_WORKTREES}my-repo--fix-bug"
  git commit --allow-empty -m "commit 1"
  git commit --allow-empty -m "commit 2"
  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && source $CURRENT --branch fix/bug"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "2▮0" ]]
}

@test "outputs correct behind count when main has commits not in branch" {
  cd "$BATS_GIT_DIR"
  git commit --allow-empty -m "main commit 1"
  git commit --allow-empty -m "main commit 2"
  git commit --allow-empty -m "main commit 3"
  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && source $CURRENT --branch fix/bug"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "0▮3" ]]
}

@test "exits 1 when called outside a git repo" {
  bats_run_zsh "cd /tmp && source $CURRENT --branch fix/bug"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 when branch is unknown" {
  bats_run_zsh "cd $BATS_GIT_DIR && source $CURRENT --branch no-such-branch"
  [[ "$status" -eq 1 ]]
}

@test "auto-detects branch when called without --branch" {
  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && source $CURRENT"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "0▮0" ]]
}

@test "exits 1 when called without --branch outside a git repo" {
  bats_run_zsh "cd /tmp && source $CURRENT"
  [[ "$status" -eq 1 ]]
}

@test "accepts repo as positional argument" {
  cd "${BATS_GIT_WORKTREES}my-repo--fix-bug"
  git commit --allow-empty -m "commit 1"
  # Run from main repo, passing worktree path as $1
  bats_run_zsh "cd $BATS_GIT_DIR && source $CURRENT ${BATS_GIT_WORKTREES}my-repo--fix-bug --branch fix/bug"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "1▮0" ]]
}
