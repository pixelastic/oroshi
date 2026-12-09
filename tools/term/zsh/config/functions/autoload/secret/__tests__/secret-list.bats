bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # A throw-away identity and an empty secrets folder, so tests never touch
  # the real ones
  age-keygen --output "$BATS_TMP_DIR/identity.key" 2>/dev/null
  bats_mock_env OROSHI_SECRET_IDENTITY "$BATS_TMP_DIR/identity.key"
  bats_mock_env OROSHI_SECRET_FOLDER "$BATS_TMP_DIR/secrets"
}

@test "shows the names sorted, with their modification date, in aligned columns" {
  bats_run_zsh "secret-write ZETA_TOKEN" <<<"zzz-value"
  bats_run_zsh "secret-write ALPHA_TOKEN" <<<"aaa-value"
  touch -d 2026-01-02 "$BATS_TMP_DIR/secrets/ALPHA_TOKEN.age"
  touch -d 2026-03-04 "$BATS_TMP_DIR/secrets/ZETA_TOKEN.age"

  bats_run_zsh "secret-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "ALPHA_TOKEN  2026-01-02" ]]
  [[ "${lines[1]}" == "ZETA_TOKEN   2026-03-04" ]]
}

@test "never prints values" {
  bats_run_zsh "secret-write MY_TOKEN" <<<"abc123"

  bats_run_zsh "secret-list"
  [[ "$output" != *"abc123"* ]]
}

@test "prints nothing and fails when no secret exists" {
  bats_run_zsh "secret-list"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
