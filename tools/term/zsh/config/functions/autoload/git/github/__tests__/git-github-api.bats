bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # The script requires a token, so it never reads the real secret store
  bats_mock_env GITHUB_TOKEN "test-token"
  bats_disable_worktree_aware
  bats_git_dir 'testrepo'
  bats_git remote add origin git@github.com:pixelastic/testrepo.git
  # Record what gh is asked to call
  gh() {
    print -r -- "$@" >"$BATS_TMP_DIR/gh-args"
    echo '{"ok":true}'
  }
  bats_mock gh
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
}

@test "calls the endpoint of the current repo with gh" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-github-api repos pulls/231"
  [[ "$status" -eq 0 ]]
  [[ "$output" == '{"ok":true}' ]]
  [[ "$(cat "$BATS_TMP_DIR/gh-args")" == 'api repos/pixelastic/testrepo/pulls/231' ]]
}

@test "calls the namespace of the repo when there is no endpoint" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-github-api repos"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/gh-args")" == 'api repos/pixelastic/testrepo' ]]
}

@test "fails when gh fails" {
  gh() {
    echo "gh: Not Found (HTTP 404)" >&2
    return 1
  }
  bats_mock gh

  bats_run_zsh "cd $BATS_GIT_DIR && git-github-api repos issues"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Not Found"* ]]
}
