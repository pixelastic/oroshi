bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  sourcePrefix="source '${OROSHI_ROOT}/tools/ai/claude/config/__lib/sessionDirectory.zsh'"
}

@test "prints the session directory inside the Oroshi cache folder" {
  bats_run_zsh "${sourcePrefix}; sessionDirectory abc-123"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$BATS_TMP_DIR/cache/claude/sessions/abc-123" ]]
}

@test "prints nothing when the session id is empty" {
  bats_run_zsh "${sourcePrefix}; sessionDirectory ''"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "prints nothing when the session id is missing" {
  bats_run_zsh "${sourcePrefix}; sessionDirectory"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "does not create the session directory" {
  bats_run_zsh "${sourcePrefix}; sessionDirectory abc-123"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/cache" ]]
}
