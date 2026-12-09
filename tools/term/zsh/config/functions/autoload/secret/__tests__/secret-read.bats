bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # A throw-away identity and an empty secrets folder, so tests never touch
  # the real ones
  age-keygen --output "$BATS_TMP_DIR/identity.key" 2>/dev/null
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/identity.key"
  bats_mock_env OROSHI_SECRET_FOLDER "$BATS_TMP_DIR/secrets"
}

@test "prints the value without a trailing newline" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"

  bats_run_zsh "secret-read MY_TOKEN | od --address-radix=n --format=c"
  [[ "$output" != *'\n'* ]]
}

@test "fails clearly when the secret is unknown" {
  bats_run_zsh "secret-read UNKNOWN_TOKEN"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Unknown secret"* ]]
  [[ "$output" == *"UNKNOWN_TOKEN"* ]]
}

@test "fails clearly when the identity is unreadable" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/missing.key"

  bats_run_zsh "secret-read MY_TOKEN"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Cannot read the identity"* ]]
}

@test "fails clearly when the identity is the wrong one" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"
  age-keygen --output "$BATS_TMP_DIR/other.key" 2>/dev/null
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/other.key"

  bats_run_zsh "secret-read MY_TOKEN"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Cannot decrypt"* ]]
  [[ "$output" != *"abc123"* ]]
}

@test "rejects an invalid name" {
  bats_run_zsh "secret-read ../MY_TOKEN"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid secret name"* ]]
}
