bats_load_library 'helper'

setup() {
  bats_tmp_dir
  gh() {
    print -r -- "$@" >"$BATS_TMP_DIR/gh-args"
    echo '{"resources":{"core":{"limit":5000,"remaining":4999}}}'
  }
  bats_mock gh
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
}

@test "asks gh for the rate limit and prints the core limit" {
  bats_run_zsh "git-github-rate-limit"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/gh-args")" == "api rate_limit --jq .resources.core" ]]
  [[ "$output" == *'"remaining":4999'* ]]
}

@test "fails when gh fails" {
  gh() {
    echo "gh: To use GitHub CLI, run: gh auth login" >&2
    return 4
  }
  bats_mock gh

  bats_run_zsh "git-github-rate-limit"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"gh auth login"* ]]
}
