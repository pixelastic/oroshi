bats_load_library 'helper'

setup() {
  bats_git_dir 'repo'
  bats_disable_worktree_aware

  local name
  for name in one two three; do
    echo "$name" > "$BATS_GIT_DIR/$name.txt"
    bats_git add "$name.txt"
    bats_git commit --quiet -m "$name commit"
  done
  COMMIT_ONE="$(git -C "$BATS_GIT_DIR" rev-parse --short HEAD~2)"
  COMMIT_TWO="$(git -C "$BATS_GIT_DIR" rev-parse --short HEAD~1)"
  COMMIT_THREE="$(git -C "$BATS_GIT_DIR" rev-parse --short HEAD)"
}

# --- Range ---

@test "summarizes only the files changed within the range" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_ONE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"two.txt"* ]]
  [[ "$output" == *"three.txt"* ]]
  [[ "$output" != *"one.txt"* ]]
  [[ "$output" == *"2 files changed"* ]]
}

@test "stops the range at --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_ONE --to $COMMIT_TWO"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"two.txt"* ]]
  [[ "$output" != *"three.txt"* ]]
}

@test "prints nothing for an empty range" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_THREE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "summarizes a range in another repo with --repo" {
  bats_run_zsh "cd /tmp && git-commit-diffstat $COMMIT_ONE --repo $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"two.txt"* ]]
  [[ "$output" == *"three.txt"* ]]
}

# --- Color ---

@test "prints no escape codes when output is not a terminal" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_ONE"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *$'\e'* ]]
}

@test "prints no escape codes with --no-color" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_ONE --no-color"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *$'\e'* ]]
}

@test "prints colored output in a terminal" {
  # script gives the command a pseudo-terminal as stdout
  bats_run_zsh "cd $BATS_GIT_DIR && script --quiet --return --command 'git-commit-diffstat $COMMIT_ONE' /dev/null"
  [[ "$output" == *"failed to create pseudo-terminal"* ]] && skip "no pseudo-terminal available"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e['* ]]
  [[ "$output" == *"two.txt"* ]]
}

# --- Errors ---

@test "fails without a start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "fails with an unknown start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat nonexistent"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Ref not found: nonexistent"* ]]
}

@test "fails with an unknown --to ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_ONE --to nonexistent"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Ref not found: nonexistent"* ]]
}

# --- Submodules ---

@test "--ignore-submodules leaves out the submodule pointer lines" {
  bats_git_submodule "$BATS_GIT_DIR" 'private'
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_THREE --no-color --ignore-submodules"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *" private "* ]]
}

@test "shows the submodule pointer lines without --ignore-submodules" {
  bats_git_submodule "$BATS_GIT_DIR" 'private'
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_THREE --no-color"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *" private "* ]]
}

# --- Include dirty ---

@test "--include-dirty counts staged, unstaged and untracked files" {
  echo "staged" > "$BATS_GIT_DIR/staged.txt"
  bats_git add staged.txt
  echo "unstaged" >> "$BATS_GIT_DIR/three.txt"
  echo "brand new" > "$BATS_GIT_DIR/untracked.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_TWO --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"three.txt"* ]]
  [[ "$output" == *"staged.txt"* ]]
  [[ "$output" == *"untracked.txt"* ]]
  [[ "$output" == *"3 files changed"* ]]
}

@test "--include-dirty leaves the index untouched" {
  echo "brand new" > "$BATS_GIT_DIR/untracked.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_TWO --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_git status --porcelain)" == "?? untracked.txt" ]]
}

@test "--include-dirty prints nothing on a clean tree at the start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_THREE --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "--include-dirty fails when combined with --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diffstat $COMMIT_ONE --to $COMMIT_TWO --include-dirty"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"--include-dirty cannot be combined with --to"* ]]
}
