bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR"
  STORE_FILE="$BATS_TMP_DIR/modes/mic2txt-model"
}

@test "together toggles to groq" {
  mkdir -p "$BATS_TMP_DIR/modes"
  echo "together" > "$STORE_FILE"

  bats_run_zsh "mic2txt-model-toggle"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STORE_FILE")" == "groq" ]]
}

@test "groq toggles to deepgram" {
  mkdir -p "$BATS_TMP_DIR/modes"
  echo "groq" > "$STORE_FILE"

  bats_run_zsh "mic2txt-model-toggle"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STORE_FILE")" == "deepgram" ]]
}

@test "deepgram toggles to parakeet" {
  mkdir -p "$BATS_TMP_DIR/modes"
  echo "deepgram" > "$STORE_FILE"

  bats_run_zsh "mic2txt-model-toggle"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STORE_FILE")" == "parakeet" ]]
}

@test "parakeet toggles back to together" {
  mkdir -p "$BATS_TMP_DIR/modes"
  echo "parakeet" > "$STORE_FILE"

  bats_run_zsh "mic2txt-model-toggle"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STORE_FILE")" == "together" ]]
}

@test "writes groq when file does not exist (default together toggles to groq)" {
  bats_run_zsh "mic2txt-model-toggle"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$STORE_FILE")" == "groq" ]]
}
