bats_load_library 'helper'

# Copy the wrapper in a fake root, next to a fake eslint_d that prints the
# environment the daemon would inherit
setup() {
  bats_tmp_dir
  mkdir --parents "$BATS_TMP_DIR/scripts/bin/eslint_d" "$BATS_TMP_DIR/node_modules/.bin"
  cp "$BATS_TEST_DIRNAME/../eslint_d" "$BATS_TMP_DIR/scripts/bin/eslint_d/eslint_d"
  cat > "$BATS_TMP_DIR/node_modules/.bin/eslint_d" <<'FAKE'
#!/usr/bin/env zsh
printf 'NODE_OPTIONS=%s\nSEED=%s\nARGS=%s\n' \
  "$NODE_OPTIONS" "$ESLINT_D_PORT_SEED" "$*"
exit ${FAKE_EXIT:-0}
FAKE
  chmod +x "$BATS_TMP_DIR/node_modules/.bin/eslint_d"
  export WRAPPER="$BATS_TMP_DIR/scripts/bin/eslint_d/eslint_d"
}

@test "preloads the port picker in the sandbox" {
  bats_run_zsh "OROSHI_SANDBOX=1 ESLINT_D_ROOT=/projects/a $WRAPPER --fix file.js"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"NODE_OPTIONS=--import "*"/__lib/preload.js"* ]]
  [[ "$output" == *"SEED=/projects/a"* ]]
  [[ "$output" == *"ARGS=--fix file.js"* ]]
}

@test "seeds the port from the current directory without ESLINT_D_ROOT" {
  bats_run_zsh "cd $BATS_TMP_DIR && OROSHI_SANDBOX=1 $WRAPPER file.js"

  [[ "$output" == *"SEED=$BATS_TMP_DIR"* ]]
}

@test "keeps the existing NODE_OPTIONS in the sandbox" {
  bats_run_zsh "OROSHI_SANDBOX=1 NODE_OPTIONS=--max-old-space-size=512 $WRAPPER file.js"

  [[ "$output" == *"--max-old-space-size=512 --import"* ]]
}

@test "preloads the port picker outside the sandbox too" {
  bats_run_zsh "ESLINT_D_ROOT=/projects/a $WRAPPER file.js"

  [[ "$output" == *"NODE_OPTIONS=--import "*"/__lib/preload.js"* ]]
  [[ "$output" == *"SEED=/projects/a"* ]]
}

@test "returns the exit code of eslint_d" {
  bats_run_zsh "OROSHI_SANDBOX=1 FAKE_EXIT=3 $WRAPPER file.js"

  [[ "$status" -eq 3 ]]
}
