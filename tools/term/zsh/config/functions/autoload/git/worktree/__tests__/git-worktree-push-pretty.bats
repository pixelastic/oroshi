bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
  bats_git_worktree 'fix/bug'
}

@test "prints the diff tree after the push, from the pre-push main HEAD" {
  # The plain push advances main, like the real one
  git-worktree-push() {
    echo "plain push" >> "$BATS_TMP_DIR/order"
    git -C "$BATS_GIT_DIR" commit --allow-empty --quiet -m "pushed work"
  }
  git-commit-diffstat-pretty() { echo "diffstat $*" >> "$BATS_TMP_DIR/order"; }
  bats_mock git-worktree-push git-commit-diffstat-pretty
  bats_disable_worktree_aware

  local preHead="$(git -C "$BATS_GIT_DIR" rev-parse HEAD)"
  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && git-worktree-push-pretty"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/order")" == "plain push"$'\n'"diffstat $preHead --repo $BATS_GIT_DIR" ]]
}

@test "returns the plain push exit code" {
  git-worktree-push() { return 3; }
  git-commit-diffstat-pretty() { :; }
  bats_mock git-worktree-push git-commit-diffstat-pretty
  bats_disable_worktree_aware

  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && git-worktree-push-pretty"
  [[ "$status" -eq 3 ]]
}

@test "prints no diff tree when the plain push fails" {
  git-worktree-push() { return 1; }
  git-commit-diffstat-pretty() { echo "called" >> "$BATS_TMP_DIR/diffstat-calls"; }
  bats_mock git-worktree-push git-commit-diffstat-pretty
  bats_disable_worktree_aware

  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && git-worktree-push-pretty"
  [[ ! -f "$BATS_TMP_DIR/diffstat-calls" ]]
}
