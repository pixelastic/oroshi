bats_load_library 'helper'

# Create in folder $1 a fake node that only prints $2 and its arguments
fake_node() {
  mkdir --parents "$1"
  printf '%s\n' '#!/usr/bin/zsh -f' "print -r -- $2 \"\$@\"" >"$1/node"
  chmod +x "$1/node"
}

setup() {
  bats_tmp_dir
  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"
}

@test "runs the login script with the global Node" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node
  # The fake node first in PATH keeps the test from running the real login,
  # which opens a browser
  fake_node "$BATS_TMP_DIR/other" other-node

  bats_run_zsh "PATH=$BATS_TMP_DIR/other:\$PATH google-login --account perso"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "global-node "*"/api/google/__lib/bin/google-login.js --account perso" ]]
}
