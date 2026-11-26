bats_load_library 'helper'

@test "returns 0 when gh succeeds" {
  gh() { return 0; }
  bats_mock gh

  bats_run_zsh "git-github-org-has-access algolia"
  [[ "$status" -eq 0 ]]
}

@test "returns 1 when gh fails" {
  gh() { return 1; }
  bats_mock gh

  bats_run_zsh "git-github-org-has-access algolia"
  [[ "$status" -eq 1 ]]
}

@test "prints the gh error message when gh fails" {
  gh() {
    echo "SAML enforcement: https://github.com/orgs/algolia/sso" >&2
    return 1
  }
  bats_mock gh

  bats_run_zsh "git-github-org-has-access algolia"
  [[ "$output" == *"https://github.com/orgs/algolia/sso"* ]]
}

@test "queries the given org" {
  gh() { echo "$@" >"$BATS_TMP_DIR/calls"; }
  bats_mock gh

  bats_run_zsh "git-github-org-has-access algolia"
  [[ "$(cat "$BATS_TMP_DIR/calls")" == *"orgs/algolia"* ]]
}
