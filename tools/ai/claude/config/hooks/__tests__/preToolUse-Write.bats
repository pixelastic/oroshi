bats_load_library 'helper'

setup() {
  bats_tmp_dir
  SCRIPT="$BATS_TEST_DIRNAME/../preToolUse-Write"

  # The hook reads these folders from the environment, so we pin them
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env OROSHI_FOLDER_PLANS "$BATS_TMP_DIR/plans"
}

# Run the hook with the given JSON on stdin (bats_run_zsh itself closes stdin)
runHook() {
  bats_run_zsh "printf %s $(printf %q "$1") | zsh $SCRIPT"
}

# Build the hook JSON for a Write on the given path
writeInput() {
  jo tool_name=Write tool_input="$(jo file_path="$1")"
}

@test "allow Write to cache folder subpath" {
  runHook "$(writeInput "$BATS_TMP_DIR/cache/claude/slack-writer/abc.md")"
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.permissionDecision' 'allow'
}

@test "allow Write to a cache folder subpath outside claude/" {
  runHook "$(writeInput "$BATS_TMP_DIR/cache/anything/abc.md")"
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.permissionDecision' 'allow'
}

@test "allow Write to state folder subpath" {
  runHook "$(writeInput "$BATS_TMP_DIR/state/claude/meetup-announce/recXXX/draft.md")"
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.permissionDecision' 'allow'
}

@test "allow Write to a state folder subpath outside claude/" {
  runHook "$(writeInput "$BATS_TMP_DIR/state/tangent/abc-123/auctioneer-cron/conclusion.md")"
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.permissionDecision' 'allow'
}

@test "allow Write inside the plans directory" {
  runHook "$(writeInput "$BATS_TMP_DIR/plans/repo--feat-foo/PRD.md")"
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.permissionDecision' 'allow'
}

@test "no decision for path outside allowlist" {
  local input='{"tool_name":"Write","tool_input":{"file_path":"/home/tim/project/src/index.js"}}'
  runHook "$input"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "no decision when file_path is absent" {
  local input='{"tool_name":"Write","tool_input":{}}'
  runHook "$input"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "no decision when file_path is empty" {
  local input='{"tool_name":"Write","tool_input":{"file_path":""}}'
  runHook "$input"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
