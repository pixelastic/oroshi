bats_load_library 'helper'

setup() {
  bats_git_dir 'repo'
  bats_git remote add origin git@github.com:pixelastic/repo.git
  git-dependencies-update() { :; }
  git-remote-current() { echo "origin"; }
  bats_mock git-dependencies-update git-remote-current
}

@test "fails when no branch name is given" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"must pass the name"* ]]
}

@test "fails when the branch already exists" {
  bats_git branch feat/existing
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/existing"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"already exists"* ]]
}

@test "fails when a tag has the same name" {
  bats_git tag feat/tagged
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/tagged"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Tag"* ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list feat/tagged)" == "" ]]
}

@test "creates the branch and switches to it" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/new"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --show-current)" == "feat/new" ]]
}

@test "bases the new branch on the current branch by default" {
  bats_git checkout --quiet -b feat/parent
  bats_git commit --quiet --allow-empty -m "parent commit"
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/child"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_GIT_DIR" rev-parse feat/child)" == "$(git -C "$BATS_GIT_DIR" rev-parse feat/parent)" ]]
}

@test "sets the remote of the new branch to the current remote" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/new"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_GIT_DIR" config branch.feat/new.remote)" == "origin" ]]
}

@test "--from bases the new branch on the given branch" {
  local mainBranch="$(git -C "$BATS_GIT_DIR" branch --show-current)"
  bats_git checkout --quiet -b feat/other
  bats_git commit --quiet --allow-empty -m "other commit"
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/new --from $mainBranch"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_GIT_DIR" rev-parse feat/new)" == "$(git -C "$BATS_GIT_DIR" rev-parse "$mainBranch")" ]]
}

@test "--from fails when the base branch does not exist" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/new --from nope"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"nope"* ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list feat/new)" == "" ]]
}

@test "--no-switch creates the branch without leaving the current one" {
  local startBranch="$(git -C "$BATS_GIT_DIR" branch --show-current)"
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/new --no-switch"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list feat/new)" != "" ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --show-current)" == "$startBranch" ]]
}

@test "--no-switch still sets the remote of the new branch" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-branch-create feat/new --no-switch"
  [[ "$(git -C "$BATS_GIT_DIR" config branch.feat/new.remote)" == "origin" ]]
}
