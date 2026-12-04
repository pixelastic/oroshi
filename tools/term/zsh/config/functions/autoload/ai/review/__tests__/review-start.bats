bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"

  # review-diff prints its first argument, so the test can check which ref it got
  review-diff() { echo "fake diff of $1"; }
  bats_mock review-diff
  bats_disable_worktree_aware

  echo "the product requirements" > "$BATS_TMP_DIR/PRD.md"
  echo "the first issue" > "$BATS_TMP_DIR/01-review-start.md"
  echo "random notes" > "$BATS_TMP_DIR/notes.md"
}

@test "creates the run folder under the state folder, named after the time and the worktree" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-start dirty $BATS_TMP_DIR/PRD.md"
  [[ "$status" -eq 0 ]]
  [[ -d "$output" ]]
  [[ "$output" =~ ^"$BATS_TMP_DIR"/state/claude/review/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{6}-my-repo$ ]]
}

@test "writes the diff to diff.txt" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-start main $BATS_TMP_DIR/PRD.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$output/diff.txt")" = "fake diff of main" ]]
}

@test "copies a PRD spec as PRD.md" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-start dirty $BATS_TMP_DIR/PRD.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$output/PRD.md")" = "the product requirements" ]]
}

@test "copies an issue spec as issue-NN.md, without the slug" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-start dirty $BATS_TMP_DIR/01-review-start.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$output/issue-01.md")" = "the first issue" ]]
  [[ ! -e "$output/01-review-start.md" ]]
}

@test "fails with a clear message on any other spec name" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-start dirty $BATS_TMP_DIR/notes.md"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"notes.md"* ]]
  [[ "$output" == *"PRD.md"* ]]
  [[ "$output" == *"NN-slug.md"* ]]
}

@test "prints the folder path only" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-start dirty $BATS_TMP_DIR/PRD.md"
  [[ "$status" -eq 0 ]]
  [[ "$(echo "$output" | wc --lines)" -eq 1 ]]
  [[ "$output" == "$BATS_TMP_DIR/state/claude/review/"* ]]
}
