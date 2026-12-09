bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # A throw-away identity and an empty secrets folder, so tests never touch
  # the real ones
  age-keygen --output "$BATS_TMP_DIR/identity.key" 2>/dev/null
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/identity.key"
  bats_mock_env OROSHI_SECRET_FOLDER "$BATS_TMP_DIR/secrets"
}

@test "lists the names, one per line, sorted" {
  bats_run_zsh "secret-write ZETA_TOKEN" <<<"zzz-value"
  bats_run_zsh "secret-write ALPHA_TOKEN" <<<"aaa-value"

  bats_run_zsh "secret-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'ALPHA_TOKEN\nZETA_TOKEN' ]]
}

@test "never prints values" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"

  bats_run_zsh "secret-list-raw"
  [[ "$output" != *"abc123"* ]]
}

@test "prints nothing when no secret exists" {
  bats_run_zsh "secret-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores files that are not secrets" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"
  touch "$BATS_TMP_DIR/secrets/README.md"

  bats_run_zsh "secret-list-raw"
  [[ "$output" == "MY_TOKEN" ]]
}
