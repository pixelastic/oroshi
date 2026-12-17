bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
  bats_git_worktree 'fix/bug'
}

@test "prints the diff tree after the pull, from the pre-pull HEAD" {
  # The plain pull advances the worktree, like the real one
  git-worktree-pull() {
    echo "plain pull" >> "$BATS_TMP_DIR/order"
    git commit --allow-empty --quiet -m "pulled work"
  }
  git-commit-diffstat-pretty() { echo "diffstat $*" >> "$BATS_TMP_DIR/order"; }
  bats_mock git-worktree-pull git-commit-diffstat-pretty
  bats_disable_worktree_aware

  local preHead="$(git -C "${BATS_GIT_WORKTREES}my-repo--fix-bug" rev-parse HEAD)"
  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && git-worktree-pull-pretty"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/order")" == "plain pull"$'\n'"diffstat $preHead" ]]
}

@test "returns the plain pull exit code" {
  git-worktree-pull() { return 3; }
  git-commit-diffstat-pretty() { :; }
  bats_mock git-worktree-pull git-commit-diffstat-pretty
  bats_disable_worktree_aware

  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && git-worktree-pull-pretty"
  [[ "$status" -eq 3 ]]
}

@test "prints no diff tree when the plain pull fails" {
  git-worktree-pull() { return 1; }
  git-commit-diffstat-pretty() { echo "called" >> "$BATS_TMP_DIR/diffstat-calls"; }
  bats_mock git-worktree-pull git-commit-diffstat-pretty
  bats_disable_worktree_aware

  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && git-worktree-pull-pretty"
  [[ ! -f "$BATS_TMP_DIR/diffstat-calls" ]]
}
