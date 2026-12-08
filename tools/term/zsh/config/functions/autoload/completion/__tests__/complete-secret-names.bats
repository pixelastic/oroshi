bats_load_library 'helper'

setup() {
  bats_tmp_dir
  mkdir --parents "$BATS_TMP_DIR/secrets"
  bats_mock_env OROSHI_SECRET_FOLDER "$BATS_TMP_DIR/secrets"
}

@test "lists the stored secret names, one per line" {
  touch "$BATS_TMP_DIR/secrets/GROQ_API_KEY.age" "$BATS_TMP_DIR/secrets/MAKE_API_KEY.age"

  bats_run_zsh "complete-secret-names"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'GROQ_API_KEY\nMAKE_API_KEY' ]]
}

@test "prints nothing when no secret is stored" {
  bats_run_zsh "complete-secret-names"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
