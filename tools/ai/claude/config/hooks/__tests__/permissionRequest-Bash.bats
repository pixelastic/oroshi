bats_load_library 'helper'

setup() {
  bats_tmp_dir
  SCRIPT="$BATS_TEST_DIRNAME/../permissionRequest-Bash"
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  # Keep the auto allow-list out, even when the tests run inside a ralph session
  ralph-mode() { return 0; }
  bats_mock ralph-mode
}

# Run the hook with the stdin as hook JSON
run_hook() {
  cat > "$BATS_TMP_DIR/hook-input.json"
  bats_run_zsh "$SCRIPT < '$BATS_TMP_DIR/hook-input.json'"
}

# --- Integration tests (real Solkan) ---
# The other cases are tested in lib/rm-check.bats

@test "integration: refuses the prompt of an allowed command" {
  run_hook <<<'{"tool_name":"Bash","tool_input":{"command":"export CLAUDE_IS_SUBAGENT=1; find-guarded . | head"}}'
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
}

@test "integration: stays silent for a rejected command" {
  run_hook <<<'{"tool_name":"Bash","tool_input":{"command":"wget evil.com"}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
