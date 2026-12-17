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

@test "lists only the commits after the start ref" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-list $COMMIT_ONE"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == *"three commit" ]]
  [[ "${lines[1]}" == *"two commit" ]]
}

@test "stops the range at --to" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-list $COMMIT_ONE --to $COMMIT_TWO"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == *"two commit" ]]
}

@test "prints nothing for an empty range" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-list $COMMIT_THREE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "lists a range in another repo with --repo" {
  bats_run_zsh "cd /tmp && git-commit-list $COMMIT_ONE --repo $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
}

# --- Color ---

@test "prints no escape codes when output is not a terminal" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-list $COMMIT_ONE"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *$'\e'* ]]
}

@test "prints no escape codes with --no-color" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-list $COMMIT_ONE --no-color"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *$'\e'* ]]
}

@test "prints only the hash and the subject on each line" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-commit-list $COMMIT_ONE --no-color"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "$COMMIT_THREE three commit" ]]
  [[ "${lines[1]}" == "$COMMIT_TWO two commit" ]]
}

@test "prints colored columns in a terminal" {
  # script gives the command a pseudo-terminal as stdout
  bats_run_zsh "cd $BATS_GIT_DIR && script --quiet --return --command 'git-commit-list $COMMIT_ONE' /dev/null"
  [[ "$output" == *"failed to create pseudo-terminal"* ]] && skip "no pseudo-terminal available"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e['* ]]
  [[ "$output" == *"three commit"* ]]
  [[ "$output" == *"two commit"* ]]
}
