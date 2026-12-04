bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  RUN_FOLDER="$BATS_TMP_DIR/run"
  mkdir -p "$RUN_FOLDER"
  echo "code findings" > "$RUN_FOLDER/review-code.md"
  echo "spec findings" > "$RUN_FOLDER/review-spec.md"
}

@test "prints the paths of both reports when both exist" {
  bats_run_zsh "review-end $RUN_FOLDER"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "$RUN_FOLDER/review-code.md" ]]
  [[ "${lines[1]}" = "$RUN_FOLDER/review-spec.md" ]]
  [[ "${#lines[@]}" -eq 2 ]]
}

@test "fails and names review-code.md when it is missing" {
  rm "$RUN_FOLDER/review-code.md"
  bats_run_zsh "review-end $RUN_FOLDER"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"review-code.md"* ]]
}

@test "fails and names review-spec.md when it is missing" {
  rm "$RUN_FOLDER/review-spec.md"
  bats_run_zsh "review-end $RUN_FOLDER"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"review-spec.md"* ]]
}

@test "leaves the run folder intact" {
  echo "the diff" > "$RUN_FOLDER/diff.txt"
  local before="$(ls --almost-all "$RUN_FOLDER")"

  bats_run_zsh "review-end $RUN_FOLDER"
  [[ "$status" -eq 0 ]]
  [[ "$(ls --almost-all "$RUN_FOLDER")" = "$before" ]]
  [[ "$(cat "$RUN_FOLDER/review-code.md")" = "code findings" ]]
  [[ "$(cat "$RUN_FOLDER/diff.txt")" = "the diff" ]]
}
