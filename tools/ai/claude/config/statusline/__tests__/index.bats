bats_load_library 'helper'

setup() {
  bats_tmp_dir

  INDEX="${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh"
}

@test "sources the main.zsh of the current OROSHI_ROOT" {
  local fakeRoot="${BATS_TMP_DIR}/oroshi"
  local fakeDir="${fakeRoot}/tools/ai/claude/config/statusline"
  mkdir -p "$fakeDir"
  echo 'print "fake main from $OROSHI_ROOT"' >"${fakeDir}/main.zsh"

  # zshenv resets OROSHI_ROOT in child shells, so override it after startup and source the entry point
  bats_run_zsh "OROSHI_ROOT='${fakeRoot}'; source '${INDEX}'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "fake main from ${fakeRoot}" ]]
}
