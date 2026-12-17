bats_load_library 'helper'

# Main repo with a submodule at ./private, history:
#   COMMIT_NONE   has no submodule
#   COMMIT_ADDED  records SUB_FIRST for private
#   COMMIT_MOVED  records SUB_SECOND for private
#   COMMIT_LAST   changes other.txt only, records SUB_SECOND for private
setup() {
  bats_git_dir 'main'
  bats_disable_worktree_aware
  export GIT_AUTHOR_NAME="Test"
  export GIT_AUTHOR_EMAIL="test@test.com"
  export GIT_COMMITTER_NAME="Test"
  export GIT_COMMITTER_EMAIL="test@test.com"
  COMMIT_NONE="$(bats_git rev-parse HEAD)"

  bats_git_submodule "$BATS_GIT_DIR" 'private'
  SUB_FIRST="$(git -C "$BATS_GIT_DIR/private" rev-parse HEAD)"
  COMMIT_ADDED="$(bats_git rev-parse HEAD)"

  git -C "$BATS_GIT_DIR/private" commit --quiet --allow-empty --message "sub second"
  SUB_SECOND="$(git -C "$BATS_GIT_DIR/private" rev-parse HEAD)"
  bats_git add private
  bats_git commit --quiet -m "move submodule"
  COMMIT_MOVED="$(bats_git rev-parse HEAD)"

  echo "other" > "$BATS_GIT_DIR/other.txt"
  bats_git add other.txt
  bats_git commit --quiet -m "unrelated commit"
  COMMIT_LAST="$(bats_git rev-parse HEAD)"
}

# --- Range translation ---

@test "prints the ids recorded at the start and at the end for a moved submodule" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_ADDED"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$SUB_FIRST $SUB_SECOND" ]]
}

@test "stops the range at --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_NONE --to $COMMIT_ADDED"
  [[ "$status" -eq 0 ]]
  [[ "$output" == " $SUB_FIRST" ]]
}

@test "prints two identical ids when the submodule did not move" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_MOVED"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$SUB_SECOND $SUB_SECOND" ]]
}

@test "prints an empty first id when the submodule is new in the range" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_NONE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == " $SUB_SECOND" ]]
}

@test "works for a repo given by --repo" {
  bats_run_zsh "cd $BATS_TMP_DIR && git-submodule-range private $COMMIT_ADDED --repo $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$SUB_FIRST $SUB_SECOND" ]]
}

# --- Errors ---

@test "fails with an error for an unknown submodule name" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range unknown $COMMIT_ADDED"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"unknown"* ]]
}

@test "fails with an error when the submodule does not exist at the end ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_NONE --to $COMMIT_NONE"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"private"* ]]
}

@test "fails with a usage error without a start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

# --- Include dirty ---

@test "--include-dirty ends the range at the checked-out commit of the submodule" {
  git -C "$BATS_GIT_DIR/private" commit --quiet --allow-empty --message "sub third"
  local subThird="$(git -C "$BATS_GIT_DIR/private" rev-parse HEAD)"
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_ADDED --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$SUB_FIRST $subThird" ]]
}

@test "--include-dirty fails when combined with --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_ADDED --to $COMMIT_MOVED --include-dirty"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--include-dirty cannot be combined with --to"* ]]
}

@test "--include-dirty fails when the submodule is not checked out" {
  git -C "$BATS_GIT_DIR" submodule deinit --force private > /dev/null 2>&1
  bats_run_zsh "cd $BATS_GIT_DIR && git-submodule-range private $COMMIT_ADDED --include-dirty"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Submodule not checked out: private"* ]]
}
