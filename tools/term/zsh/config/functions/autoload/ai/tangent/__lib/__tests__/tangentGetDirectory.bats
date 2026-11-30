bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/tangent/__lib/tangentGetDirectory.zsh'"
}

@test "prints the folder of a main session" {
  bats_run_zsh "${sourcePrefix}; tangentGetDirectory main-1"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$BATS_TMP_DIR/state/tangent/main-1" ]]
}

@test "prints the folder of one tangent when a slug is given" {
  bats_run_zsh "${sourcePrefix}; tangentGetDirectory main-1 naming"
  [[ "$output" == "$BATS_TMP_DIR/state/tangent/main-1/naming" ]]
}

@test "fails without a main session id" {
  bats_run_zsh "${sourcePrefix}; tangentGetDirectory"
  [[ "$status" -ne 0 ]]
}
