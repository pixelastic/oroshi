bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware
  bats_git_dir 'testrepo'
  bats_git remote add origin git@github.com:pixelastic/testrepo.git
  # Stub the secret store and record what curl is asked to send
  secret-get() {
    [[ "$1" == "GITHUB_TOKEN_READONLY" ]] || return 1
    printf "readonly-token"
  }
  curl() {
    print -r -- "$@" >"$BATS_TMP_DIR/curl-args"
    echo '{"ok":true}'
  }
  bats_mock secret-get curl
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
}

@test "sends the read-only token to the endpoint of the current repo" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-github-api repos pulls/231"
  [[ "$status" -eq 0 ]]
  [[ "$output" == '{"ok":true}' ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == '--silent --header authorization: Bearer readonly-token https://api.github.com/repos/pixelastic/testrepo/pulls/231' ]]
}

@test "fails clearly when the secret is not stored" {
  secret-get() {
    echo "Unknown secret GITHUB_TOKEN_READONLY, set it with: secret-set GITHUB_TOKEN_READONLY" >&2
    return 1
  }
  bats_mock secret-get

  bats_run_zsh "cd $BATS_GIT_DIR && git-github-api repos issues"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"secret-set GITHUB_TOKEN_READONLY"* ]]
  [[ ! -e "$BATS_TMP_DIR/curl-args" ]]
}
