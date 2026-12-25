bats_load_library 'helper'

# Copy the wrapper and node-global in a fake root, next to a fake eslint_d in its
# workspace. A fake global Node prints the script it receives and the
# environment the daemon would inherit
setup() {
  bats_tmp_dir
  local functionPath="tools/term/zsh/config/functions/autoload/node"
  local workspace="$BATS_TMP_DIR/tools/_languages/javascript/eslint_d"

  mkdir --parents \
    "$BATS_TMP_DIR/scripts/bin/eslint_d" \
    "$BATS_TMP_DIR/$functionPath" \
    "$workspace/node_modules/.bin" \
    "$BATS_TMP_DIR/state/node/bin" \
    "$BATS_TMP_DIR/other"
  cp "$BATS_TEST_DIRNAME/../eslint_d" "$BATS_TMP_DIR/scripts/bin/eslint_d/eslint_d"
  cp "$OROSHI_ROOT/$functionPath/node-global" "$BATS_TMP_DIR/$functionPath/node-global"
  touch "$workspace/node_modules/.bin/eslint_d"

  cat > "$BATS_TMP_DIR/state/node/bin/node" <<'FAKE'
#!/usr/bin/zsh -f
printf 'SCRIPT=%s\nNODE_OPTIONS=%s\nSEED=%s\n' \
  "$1" "$NODE_OPTIONS" "$ESLINT_D_PORT_SEED"
shift
print -r -- "ARGS=$*"
exit ${FAKE_EXIT:-0}
FAKE
  printf '#!/usr/bin/zsh -f\nprint WRONG_NODE\n' > "$BATS_TMP_DIR/other/node"
  chmod +x "$BATS_TMP_DIR/state/node/bin/node" "$BATS_TMP_DIR/other/node"

  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"
  export WRAPPER="$BATS_TMP_DIR/scripts/bin/eslint_d/eslint_d"
  export BINARY="$workspace/node_modules/.bin/eslint_d"
}

@test "reaches the eslint_d of its workspace from any folder" {
  bats_run_zsh "cd $BATS_TMP_DIR/other && $WRAPPER file.js"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"SCRIPT=$BINARY"$'\n'* ]]
}

@test "runs on the global Node when PATH offers another node" {
  bats_run_zsh "PATH=$BATS_TMP_DIR/other:\$PATH $WRAPPER file.js"

  [[ "$output" == *"SCRIPT=$BINARY"* ]]
  [[ "$output" != *"WRONG_NODE"* ]]
}

@test "preloads the port picker" {
  bats_run_zsh "NODE_OPTIONS= ESLINT_D_ROOT=/projects/a $WRAPPER --fix file.js"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"NODE_OPTIONS=--import "*"/__lib/preload.js"* ]]
  [[ "$output" == *"SEED=/projects/a"* ]]
  [[ "$output" == *"ARGS=--fix file.js"* ]]
}

@test "seeds the port from the current directory without ESLINT_D_ROOT" {
  bats_run_zsh "cd $BATS_TMP_DIR && $WRAPPER file.js"

  [[ "$output" == *"SEED=$BATS_TMP_DIR"* ]]
}

@test "keeps the existing NODE_OPTIONS" {
  bats_run_zsh "NODE_OPTIONS=--max-old-space-size=512 $WRAPPER file.js"

  [[ "$output" == *"--max-old-space-size=512 --import"* ]]
}

@test "returns the exit code of eslint_d" {
  bats_run_zsh "FAKE_EXIT=3 $WRAPPER file.js"

  [[ "$status" -eq 3 ]]
}
