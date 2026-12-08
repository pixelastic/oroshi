bats_load_library 'helper'

setup() {
  bats_tmp_dir
  secret-get() {
    [[ "$1" == "GITHUB_TOKEN_READONLY" ]] || return 1
    printf "readonly-token"
  }
  curl() {
    print -r -- "$@" >"$BATS_TMP_DIR/curl-args"
    echo '{"resources":{"core":{"limit":5000,"remaining":4999}}}'
  }
  bats_mock secret-get curl
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
}

@test "sends the read-only token and prints the core limit" {
  bats_run_zsh "git-github-rate-limit"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *'Authorization: Bearer readonly-token'* ]]
  [[ "$output" == *'"remaining": 4999'* ]]
}

@test "fails clearly when the secret is not stored" {
  secret-get() {
    echo "Unknown secret GITHUB_TOKEN_READONLY, set it with: secret-set GITHUB_TOKEN_READONLY" >&2
    return 1
  }
  bats_mock secret-get

  bats_run_zsh "git-github-rate-limit"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"secret-set GITHUB_TOKEN_READONLY"* ]]
  [[ ! -e "$BATS_TMP_DIR/curl-args" ]]
}
