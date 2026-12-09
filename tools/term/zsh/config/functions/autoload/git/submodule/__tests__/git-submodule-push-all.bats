bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Default mocks: one checked-out submodule, clean, ahead
  git-submodule-list-raw() { echo "sub▮abc12345▮main"; }
  git-directory-dirty-count() { echo 0; }
  git-branch-push-status() { echo ahead; }
  git-branch-push() { echo "$@" >>"$BATS_TMP_DIR/push-calls.txt"; }
  bats_mock git-submodule-list-raw git-directory-dirty-count git-branch-push-status git-branch-push

  mkdir --parents "$BATS_TMP_DIR/repo/sub"
  touch "$BATS_TMP_DIR/repo/sub/.git"
}

@test "pushes an ahead submodule and prints one line" {
  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "pushed sub" ]]
  [[ "$(cat "$BATS_TMP_DIR/push-calls.txt")" == "--repo $BATS_TMP_DIR/repo/sub" ]]
}

@test "forwards only --no-verify and --dry-run" {
  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo --no-verify --dry-run --force"
  [[ "$status" -eq 0 ]]
  local calls="$(cat "$BATS_TMP_DIR/push-calls.txt")"
  [[ "$calls" == *"--no-verify"* ]]
  [[ "$calls" == *"--dry-run"* ]]
  [[ "$calls" != *"--force"* ]]
}

@test "skips a dirty submodule with a notice" {
  git-directory-dirty-count() { echo 2; }
  bats_mock git-directory-dirty-count

  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo"
  [[ "$output" == "skipped sub (dirty)" ]]
  [[ ! -f "$BATS_TMP_DIR/push-calls.txt" ]]
}

@test "skips a never-pushed submodule with a spaced reason" {
  git-branch-push-status() { echo never_pushed; }
  bats_mock git-branch-push-status

  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo"
  [[ "$output" == "skipped sub (never pushed)" ]]
  [[ ! -f "$BATS_TMP_DIR/push-calls.txt" ]]
}

@test "skips an identical submodule silently" {
  git-branch-push-status() { echo identical; }
  bats_mock git-branch-push-status

  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ ! -f "$BATS_TMP_DIR/push-calls.txt" ]]
}

@test "skips a submodule that is not checked out silently" {
  rm "$BATS_TMP_DIR/repo/sub/.git"

  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ ! -f "$BATS_TMP_DIR/push-calls.txt" ]]
}

@test "stops with a non-zero exit when a push fails" {
  git-branch-push() { return 1; }
  bats_mock git-branch-push

  bats_run_zsh "git-submodule-push-all --repo $BATS_TMP_DIR/repo"
  [[ "$status" -ne 0 ]]
  [[ "$output" != *"pushed"* ]]
}
