bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'

  # Create a bare remote and push main to it
  local remote="$BATS_TMP_DIR/bare-remote.git"
  git init --bare --quiet --initial-branch=main "$remote"
  bats_git remote add origin "$remote"
  bats_git push --quiet --set-upstream origin main
}

@test "returns identical when the repo is in sync with its remote" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push-status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "identical" ]]
}

@test "returns ahead when the repo has unpushed commits" {
  bats_git commit --allow-empty --quiet --message="local work"

  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push-status"
  [[ "$output" == "ahead" ]]
}

@test "reads the status of the repo passed with --repo" {
  bats_git commit --allow-empty --quiet --message="local work"

  bats_run_zsh "cd $BATS_TMP_DIR && git-branch-push-status --repo $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "ahead" ]]
}

@test "reads the status of the given branch of the repo passed with --repo" {
  bats_run_zsh "cd $BATS_TMP_DIR && git-branch-push-status main --repo $BATS_GIT_DIR"
  [[ "$output" == "identical" ]]
}
