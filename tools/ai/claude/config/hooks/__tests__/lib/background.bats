bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  STATE_FILE="$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline/state.json"
  sourcePrefix="source '${BATS_TEST_DIRNAME}/../../lib/input.zsh'; source '${BATS_TEST_DIRNAME}/../../lib/background.zsh'"
}

# backgroundFlagWrite

@test "backgroundFlagWrite prefixes the description with the bg flag and the tool use id" {
  bats_run_zsh "${sourcePrefix}; hookInit; backgroundFlagWrite bg; inputKeyRead '.tool_input.description'" \
    <<<'{"tool_use_id":"toolu_01abc","tool_input":{"description":"Wait for build"}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" = "[bg:toolu_01abc] Wait for build" ]]
}

@test "backgroundFlagWrite prefixes the description with the monitor flag" {
  bats_run_zsh "${sourcePrefix}; hookInit; backgroundFlagWrite monitor; inputKeyRead '.tool_input.description'" \
    <<<'{"tool_use_id":"toolu_01abc","tool_input":{"description":"Watch logs"}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" = "[monitor:toolu_01abc] Watch logs" ]]
}

@test "backgroundFlagWrite writes the flag alone when there is no description" {
  bats_run_zsh "${sourcePrefix}; hookInit; backgroundFlagWrite bg; inputKeyRead '.tool_input.description'" \
    <<<'{"tool_use_id":"toolu_01abc","tool_input":{"command":"sleep 9"}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" = "[bg:toolu_01abc]" ]]
}

# backgroundStateSave

@test "backgroundStateSave splits the flagged tasks into shells and monitors" {
  local hookJson='{"session_id":"abc-123","background_tasks":[
    {"id":"b1","type":"shell","status":"running","description":"[bg:toolu_1] Build","command":"make"},
    {"id":"m1","type":"shell","status":"running","description":"[monitor:toolu_2] Logs","command":"tail -f x"},
    {"id":"p1","type":"shell","status":"running","description":"plain","command":"ls"}]}'
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '$hookJson'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.shells' "$STATE_FILE")" = '[{"id":"b1","status":"running","description":"[bg:toolu_1] Build"}]' ]]
  [[ "$(jq --compact-output '.monitors' "$STATE_FILE")" = '[{"id":"m1","status":"running","description":"[monitor:toolu_2] Logs"}]' ]]
}

@test "backgroundStateSave saves the background subagents" {
  local hookJson='{"session_id":"abc-123","background_tasks":[
    {"id":"a1","type":"subagent","status":"running","description":"Code review"},
    {"id":"b1","type":"shell","status":"running","description":"[bg:toolu_1] Build","command":"make"}]}'
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '$hookJson'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.subagents' "$STATE_FILE")" = '[{"id":"a1","status":"running","description":"Code review"}]' ]]
}

@test "backgroundStateSave empties the stale subagents when none is left in the background" {
  mkdir --parents "$(dirname "$STATE_FILE")"
  echo '{"subagents":[{"id":"old","status":"running","description":"Fetch docs"}]}' >"$STATE_FILE"
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '{\"session_id\":\"abc-123\",\"background_tasks\":[]}'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.subagents' "$STATE_FILE")" = '[]' ]]
}

@test "backgroundStateSave empties shells, monitors and subagents when no task is left" {
  mkdir --parents "$(dirname "$STATE_FILE")"
  echo '{"shells":[{"id":"old"}],"monitors":[{"id":"old"}],"subagents":[{"id":"old"}]}' >"$STATE_FILE"
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '{\"session_id\":\"abc-123\"}'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '[.shells, .monitors, .subagents]' "$STATE_FILE")" = '[[],[],[]]' ]]
}

@test "backgroundStateSave keeps the other keys of the state file" {
  mkdir --parents "$(dirname "$STATE_FILE")"
  echo '{"other":{"key":"value"}}' >"$STATE_FILE"
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '{\"session_id\":\"abc-123\"}'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.other' "$STATE_FILE")" = '{"key":"value"}' ]]
}

@test "backgroundStateSave starts from an empty object when the state file is invalid" {
  mkdir --parents "$(dirname "$STATE_FILE")"
  echo 'not json' >"$STATE_FILE"
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '{\"session_id\":\"abc-123\"}'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.' "$STATE_FILE")" = '{"shells":[],"monitors":[],"subagents":[]}' ]]
}

@test "backgroundStateSave writes nothing without a session id" {
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '{\"background_tasks\":[]}'"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/cache" ]]
}

@test "backgroundStateSave creates the statusline folder when it is missing" {
  mkdir --parents "$BATS_TMP_DIR/cache/claude/sessions/abc-123"
  bats_run_zsh "${sourcePrefix}; backgroundStateSave '{\"session_id\":\"abc-123\"}'"
  [[ "$status" -eq 0 ]]
  [[ -d "$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline" ]]
  [[ -f "$STATE_FILE" ]]
}
