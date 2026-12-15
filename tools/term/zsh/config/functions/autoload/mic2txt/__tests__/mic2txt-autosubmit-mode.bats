bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR"
  STORE_FILE="$BATS_TMP_DIR/modes/mic2txt-autosubmit"
}

@test "outputs enabled when modes/mic2txt-autosubmit does not exist" {
  bats_run_zsh "mic2txt-autosubmit-mode"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "enabled" ]]
}

@test "outputs the file content when modes/mic2txt-autosubmit exists" {
  mkdir -p "$BATS_TMP_DIR/modes"
  echo "clipboard" > "$STORE_FILE"

  bats_run_zsh "mic2txt-autosubmit-mode"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "clipboard" ]]
}
