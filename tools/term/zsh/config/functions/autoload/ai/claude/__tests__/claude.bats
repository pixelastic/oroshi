bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # The tests can run inside a sandbox, where claude never nests another one
  unset OROSHI_SANDBOX

  # Mock OROSHI_ROOT with a fake claude binary
  bats_mock_env OROSHI_ROOT "$BATS_TMP_DIR/oroshi"
  bats_mock_env OROSHI_ROOT_MAIN "$BATS_TMP_DIR/main"
  FAKE_BINARY="$BATS_TMP_DIR/oroshi/tools/ai/claude/node_modules/.bin/claude"
  mkdir -p "${FAKE_BINARY%/*}"
  printf '#!/bin/zsh\nexit 0\n' > "$FAKE_BINARY"
  chmod +x "$FAKE_BINARY"

  # Mock collaborators by default: no-op cleanup and sandbox
  kitty-tab-notification-remove() { :; }
  sandbox() { "$@"; }
  bats_mock kitty-tab-notification-remove sandbox
}

# Fake binary that logs its args
_fake_binary_logging_calls() {
  printf '#!/bin/zsh\necho "binary $*" >> "$BATS_TMP_DIR/calls.txt"\n' > "$FAKE_BINARY"
  chmod +x "$FAKE_BINARY"
}

@test "runs the claude binary of the claude workspace from any folder" {
  printf '#!/bin/zsh\ntouch "$BATS_TMP_DIR/binary-called"\n' > "$FAKE_BINARY"
  chmod +x "$FAKE_BINARY"

  bats_run_zsh "cd /; claude"

  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/binary-called" ]]
}

@test "calls kitty-tab-notification-remove after exit" {
  kitty-tab-notification-remove() { touch "$BATS_TMP_DIR/remove-called"; }
  bats_mock kitty-tab-notification-remove

  bats_run_zsh "claude"

  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/remove-called" ]]
}

# --- Sandbox ---

@test "runs claude through the sandbox command" {
  _fake_binary_logging_calls
  sandbox() {
    echo "sandbox $*" >> "$BATS_TMP_DIR/sandbox-calls.txt"
    "$@"
  }
  bats_mock sandbox

  bats_run_zsh "claude --resume abc"

  [[ "$(cat "$BATS_TMP_DIR/sandbox-calls.txt")" == "sandbox $FAKE_BINARY --resume abc" ]]
}

@test "skips the sandbox and hides the flag from claude when --no-sandbox is passed" {
  _fake_binary_logging_calls

  bats_run_zsh "claude --no-sandbox --resume abc"

  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == "binary --resume abc" ]]
  [[ ! -f "$BATS_TMP_DIR/sandbox-calls.txt" ]]
}

@test "skips the sandbox when already inside a nono sandbox" {
  _fake_binary_logging_calls

  bats_run_zsh "OROSHI_SANDBOX=1 claude mcp list"

  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == "binary mcp list" ]]
  [[ ! -f "$BATS_TMP_DIR/sandbox-calls.txt" ]]
}
