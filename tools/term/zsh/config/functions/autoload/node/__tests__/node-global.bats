bats_load_library 'helper'

# Create in folder $1 a fake node that prints $2 and its arguments, then exits $3
fake_node() {
  mkdir --parents "$1"
  printf '%s\n' '#!/usr/bin/zsh -f' "print -r -- $2 \"\${(j:|:)@}\"" "exit ${3:-0}" >"$1/node"
  chmod +x "$1/node"
}

setup() {
  bats_tmp_dir
  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"
}

@test "runs the global Node even when PATH offers another node" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node
  fake_node "$BATS_TMP_DIR/other" other-node

  bats_run_zsh "PATH=$BATS_TMP_DIR/other:\$PATH node-global"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "global-node " ]]
}

@test "forwards its arguments and the exit code" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node 3

  bats_run_zsh "node-global script.js --flag 'two words'"
  [[ "$status" -eq 3 ]]
  [[ "$output" == "global-node script.js|--flag|two words" ]]
}

@test "forwards --help to the script when it is not the first argument" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node

  bats_run_zsh "node-global script.js --help"
  [[ "$output" == "global-node script.js|--help" ]]
}
