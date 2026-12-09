bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # A throw-away identity and an empty secrets folder, so tests never touch
  # the real ones
  age-keygen --output "$BATS_TMP_DIR/identity.key" 2>/dev/null
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/identity.key"
  bats_mock_env OROSHI_SECRET_FOLDER "$BATS_TMP_DIR/secrets"
}

@test "stores the value so that secret-read returns it" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"
  [[ "$status" -eq 0 ]]

  bats_run_zsh "secret-read MY_TOKEN"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "abc123" ]]
}

@test "keeps the latest value when set twice" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"first"
  bats_run_zsh "secret-write MY_TOKEN" <<<"second"

  bats_run_zsh "secret-read MY_TOKEN"
  [[ "$output" == "second" ]]
}

@test "writes one encrypted file per secret, never the plain value" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"

  [[ -f "$BATS_TMP_DIR/secrets/MY_TOKEN.age" ]]
  [[ "$(grep --count "abc123" "$BATS_TMP_DIR/secrets/MY_TOKEN.age")" == "0" ]]
}

@test "rejects a lowercase name" {
  bats_run_zsh "secret-write my_token" <<<"abc123"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid secret name"* ]]
}

@test "rejects a name with a path separator" {
  bats_run_zsh "secret-write ../MY_TOKEN" <<<"abc123"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid secret name"* ]]
  [[ ! -e "$BATS_TMP_DIR/MY_TOKEN.age" ]]
}

@test "rejects a missing name" {
  bats_run_zsh "secret-write" <<<"abc123"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "rejects an empty value" {
  bats_run_zsh "secret-write MY_TOKEN" </dev/null
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Empty value"* ]]
  [[ ! -e "$BATS_TMP_DIR/secrets/MY_TOKEN.age" ]]
}

@test "fails clearly when the identity is unreadable" {
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/missing.key"

  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Cannot read the identity"* ]]
}

@test "stores the value given as second argument" {
  bats_run_zsh "secret-write MY_TOKEN abc123"
  [[ "$status" -eq 0 ]]

  bats_run_zsh "secret-read MY_TOKEN"
  [[ "$output" == "abc123" ]]
}

@test "prefers the second argument over stdin" {
  bats_run_zsh "secret-write MY_TOKEN fromArgument" <<<"fromStdin"

  bats_run_zsh "secret-read MY_TOKEN"
  [[ "$output" == "fromArgument" ]]
}
