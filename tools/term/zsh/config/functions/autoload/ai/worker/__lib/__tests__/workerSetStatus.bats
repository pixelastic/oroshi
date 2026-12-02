bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/worker/__lib/workerSetStatus.zsh'"
}

@test "writes the status in status.txt" {
  bats_run_zsh "${sourcePrefix}; workerSetStatus $BATS_TMP_DIR closed"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/status.txt")" == "closed" ]]
}

@test "replaces the previous status" {
  echo "open" >"$BATS_TMP_DIR/status.txt"
  bats_run_zsh "${sourcePrefix}; workerSetStatus $BATS_TMP_DIR acknowledged"
  [[ "$(cat "$BATS_TMP_DIR/status.txt")" == "acknowledged" ]]
}

@test "rejects an unknown status" {
  bats_run_zsh "${sourcePrefix}; workerSetStatus $BATS_TMP_DIR bogus"
  [[ "$status" -ne 0 ]]
  [[ ! -f "$BATS_TMP_DIR/status.txt" ]]
}
