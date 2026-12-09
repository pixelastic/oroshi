bats_load_library 'helper'

setup() {
  bats_tmp_dir
  secret-read() {
    [[ "$1" == "GITHUB_TOKEN" ]] || return 1
    printf "readonly-token"
  }
  curl() {
    print -r -- "$@" >"$BATS_TMP_DIR/curl-args"
    echo '{"resources":{"core":{"limit":5000,"remaining":4999}}}'
  }
  bats_mock secret-read curl
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
}

@test "sends the token and prints the core limit" {
  bats_run_zsh "git-github-rate-limit"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *'Authorization: Bearer readonly-token'* ]]
  [[ "$output" == *'"remaining": 4999'* ]]
}

@test "fails clearly when the secret is not stored" {
  secret-read() {
    echo "Unknown secret GITHUB_TOKEN, set it with: secret-write GITHUB_TOKEN" >&2
    return 1
  }
  bats_mock secret-read

  bats_run_zsh "git-github-rate-limit"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"secret-write GITHUB_TOKEN"* ]]
  [[ ! -e "$BATS_TMP_DIR/curl-args" ]]
}
