bats_load_library 'helper'

setup() {
  bats_git_dir 'repo'
  bats_disable_worktree_aware

  echo "base" > "$BATS_GIT_DIR/file.txt"
  bats_git add file.txt
  bats_git commit --quiet -m "base commit"
  COMMIT_BASE="$(git -C "$BATS_GIT_DIR" rev-parse --short HEAD)"

  echo "intermediate" > "$BATS_GIT_DIR/file.txt"
  bats_git add file.txt
  bats_git commit --quiet -m "intermediate commit"
  COMMIT_MIDDLE="$(git -C "$BATS_GIT_DIR" rev-parse --short HEAD)"

  echo "final" > "$BATS_GIT_DIR/file.txt"
  echo "extra" > "$BATS_GIT_DIR/extra.txt"
  bats_git add file.txt extra.txt
  bats_git commit --quiet -m "final commit"
  COMMIT_LAST="$(git -C "$BATS_GIT_DIR" rev-parse --short HEAD)"
}

# --- Range ---

@test "prints the net diff of the range, not intermediate commits" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_BASE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"-base"* ]]
  [[ "$output" == *"+final"* ]]
  [[ "$output" == *"extra.txt"* ]]
  [[ "$output" != *"intermediate"* ]]
}

@test "stops the range at --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_BASE --to $COMMIT_MIDDLE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"+intermediate"* ]]
  [[ "$output" != *"+final"* ]]
}

@test "prints nothing for an empty range" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_LAST"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints a range in another repo with --repo" {
  bats_run_zsh "cd /tmp && git-commit-diff $COMMIT_BASE --repo $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"+final"* ]]
}

# --- Color ---

@test "prints no escape codes when output is not a terminal" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_BASE"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *$'\e'* ]]
}

@test "prints no escape codes with --no-color" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_BASE --no-color"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *$'\e'* ]]
}

@test "prints colored output in a terminal" {
  # script gives the command a pseudo-terminal as stdout
  bats_run_zsh "cd $BATS_GIT_DIR && script --quiet --return --command 'git-commit-diff $COMMIT_BASE' /dev/null"
  [[ "$output" == *"failed to create pseudo-terminal"* ]] && skip "no pseudo-terminal available"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e['* ]]
  [[ "$output" == *"final"* ]]
}

# --- Errors ---

@test "fails without a start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "fails with an unknown start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff nonexistent"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Ref not found: nonexistent"* ]]
}

@test "fails with an unknown --to ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_BASE --to nonexistent"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Ref not found: nonexistent"* ]]
}

# --- Submodules ---

@test "--ignore-submodules leaves out the submodule pointer lines" {
  bats_git_submodule "$BATS_GIT_DIR" 'private'
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_LAST --no-color --ignore-submodules"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"Subproject commit"* ]]
}

@test "shows the submodule pointer lines without --ignore-submodules" {
  bats_git_submodule "$BATS_GIT_DIR" 'private'
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_LAST --no-color"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Subproject commit"* ]]
}

# --- Include dirty ---

@test "--include-dirty adds staged, unstaged and untracked changes to the range" {
  echo "staged" > "$BATS_GIT_DIR/extra.txt"
  bats_git add extra.txt
  echo "unstaged" >> "$BATS_GIT_DIR/file.txt"
  echo "brand new" > "$BATS_GIT_DIR/untracked.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_MIDDLE --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"+final"* ]]
  [[ "$output" == *"+staged"* ]]
  [[ "$output" == *"+unstaged"* ]]
  [[ "$output" == *"new file mode"* ]]
  [[ "$output" == *"+brand new"* ]]
}

@test "--include-dirty leaves the index untouched" {
  echo "brand new" > "$BATS_GIT_DIR/untracked.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_MIDDLE --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_git status --porcelain)" == "?? untracked.txt" ]]
}

@test "--include-dirty prints nothing on a clean tree at the start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_LAST --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "--include-dirty fails when combined with --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_BASE --to $COMMIT_MIDDLE --include-dirty"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"--include-dirty cannot be combined with --to"* ]]
}

@test "--include-dirty shows untracked files with spaces and accents in their name" {
  echo "brand new" > "$BATS_GIT_DIR/été notes.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-diff $COMMIT_LAST --no-color --include-dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"+brand new"* ]]
  [[ "$(bats_git status --porcelain)" == *"notes.txt"* ]]
  [[ "$(bats_git status --porcelain)" == "??"* ]]
}
