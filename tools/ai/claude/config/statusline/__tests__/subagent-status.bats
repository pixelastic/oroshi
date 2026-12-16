bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  export STATE_FILE="$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline/state.json"
}

# Build a subagentStatusLine payload from "id:type:status" arguments
subagent_json() {
  local tasks=()
  for task in "$@"; do
    local taskId taskType taskStatus
    IFS=: read -r taskId taskType taskStatus <<<"$task"
    tasks+=("$(jo id="$taskId" type="$taskType" status="$taskStatus")")
  done
  jo session_id=abc-123 columns=120 tasks="$(jo -a "${tasks[@]}")"
}

# Run statusline-subagent on the input.json fixture
subagent_exec() {
  bats_run_zsh "${OROSHI_ROOT}/tools/ai/claude/config/statusline/subagent-status" <"${BATS_TMP_DIR}/input.json"
}

subagent_run() {
  subagent_json "$@" >"${BATS_TMP_DIR}/input.json"
  subagent_exec
}

@test "writes no state file, the Stop hook owns the subagents" {
  subagent_run "a1:local_agent:running" "b1:local_bash:pending"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/cache" ]]
}

@test "leaves an existing statusline/state.json untouched" {
  mkdir -p "$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline"
  echo '{"other":{"key":"value"},"subagents":[{"id":"old","status":"running"}]}' >"$STATE_FILE"

  subagent_run "a1:local_agent:running"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.' "$STATE_FILE")" == '{"other":{"key":"value"},"subagents":[{"id":"old","status":"running"}]}' ]]
}

@test "prints one hiding line per task with its id and an empty content" {
  subagent_run "a1:local_agent:running" "b1:local_bash:pending"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == '{"id":"a1","content":""}' ]]
  [[ "${lines[1]}" == '{"id":"b1","content":""}' ]]
}

@test "prints hiding lines for tasks of every status" {
  subagent_run "a1:local_agent:completed" "a2:local_agent:killed" "a3:local_agent:failed" "w1:local_workflow:paused"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --slurp --compact-output '[.[].id]' <<<"$output")" == '["a1","a2","a3","w1"]' ]]
}

@test "prints valid JSON on each line" {
  subagent_run "a1:local_agent:running" "a2:local_agent:completed"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  for line in "${lines[@]}"; do
    jq --exit-status '.content == ""' <<<"$line"
  done
}

@test "prints nothing when the tasks list is empty" {
  echo '{"session_id":"abc-123","columns":120,"tasks":[]}' >"${BATS_TMP_DIR}/input.json"
  subagent_exec
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints hiding lines even without a session id" {
  jo columns=120 tasks="$(jo -a "$(jo id=a1 type=local_agent status=running)")" >"${BATS_TMP_DIR}/input.json"
  subagent_exec
  [[ "$status" -eq 0 ]]
  [[ "$output" == '{"id":"a1","content":""}' ]]
}
