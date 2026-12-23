bats_load_library 'helper'

setup() {
  bats_tmp_dir
  hooksDirectory="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
  sourcePrefix="source '${hooksDirectory}/lib/rm-check.zsh'"
  journal="$BATS_TMP_DIR/state/claude/rm-check.jsonl"
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  ralph-mode() { return 0; }
  bats_mock ralph-mode

  # solkanEvaluate stand-in: records its arguments and gives the MOCK_VERDICT verdict
  cat > "$BATS_TMP_DIR/solkan-mock.zsh" <<'ZSH'
solkanEvaluate() {
  print -r -- "$*" >> "$BATS_TMP_DIR/solkan-calls"
  SOLKAN_VERDICT="$MOCK_VERDICT"
  SOLKAN_ALLOWED=(${=MOCK_ALLOWED})
}
ZSH
}

# Run rmCheckAnswer with the stdin as hook JSON and solkanEvaluate mocked
runAnswer() {
  cat > "$BATS_TMP_DIR/hook-input.json"
  bats_run_zsh "${sourcePrefix}; source '$BATS_TMP_DIR/solkan-mock.zsh'; hookInit < '$BATS_TMP_DIR/hook-input.json'; rmCheckAnswer"
}

@test "denies with the guidance a command Solkan allows, evaluated without token-saving rewrites" {
  export MOCK_VERDICT="allow"
  runAnswer <<<'{"tool_name":"Bash","tool_input":{"command":"echo hello"}}'
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.hookEventName' 'PermissionRequest'
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
  local message="$(jq --raw-output '.hookSpecificOutput.decision.message' <<<"$output")"
  [[ "$message" == *"could not be sure it read this command"* ]]
  [[ "$message" == *"plain syntax that both bash and zsh read"* ]]
  [[ "$message" == *"do not resend it"*"ask the user"* ]]
  [[ "$(cat "$BATS_TMP_DIR/solkan-calls")" == "--skip-token-saving echo hello" ]]
}

@test "prints nothing for a command Solkan rejects" {
  export MOCK_VERDICT="reject"
  runAnswer <<<'{"tool_name":"Bash","tool_input":{"command":"wget evil.com"}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "denies a subagent command like a main one" {
  export MOCK_VERDICT="allow"
  runAnswer <<<'{"tool_name":"Bash","agent_id":"agent-1","tool_input":{"command":"echo hello"}}'
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
}

@test "prints nothing for an invalid input or an empty command, without calling Solkan" {
  export MOCK_VERDICT="allow"
  local input
  for input in 'not json' '' '{"tool_input":{}}' '{"tool_input":{"command":"  "}}'; do
    runAnswer <<<"$input"
    [[ "$status" -eq 0 ]]
    [[ "$output" == "" ]]
  done
  [[ ! -f "$BATS_TMP_DIR/solkan-calls" ]]
}

@test "prints nothing when Solkan fails" {
  solkan() {
    print x > "$BATS_TMP_DIR/solkan-calls"
    return 127
  }
  bats_mock solkan

  bats_run_zsh "${sourcePrefix}; hookInit; rmCheckAnswer" <<<'{"tool_input":{"command":"echo hello"}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ -f "$BATS_TMP_DIR/solkan-calls" ]]
}

@test "stays silent for an allowed command running rm, and journals it" {
  export MOCK_VERDICT="allow"
  local name
  for name in rm /bin/rm; do
    export MOCK_ALLOWED="echo $name"
    runAnswer <<<'{"tool_name":"Bash","tool_input":{"command":"echo hello"}}'
    [[ "$status" -eq 0 ]]
    [[ "$output" == "" ]]
  done
  [[ "$(jq --raw-output '.decision' "$journal")" == $'silent\nsilent' ]]
}

@test "denies an allowed command whose names only contain rm" {
  export MOCK_VERDICT="allow"
  export MOCK_ALLOWED="rmdir charm /bin/confirm"
  runAnswer <<<'{"tool_name":"Bash","tool_input":{"command":"echo hello"}}'
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
}

@test "journals a refused command with all fields" {
  export MOCK_VERDICT="allow"
  runAnswer <<<'{"session_id":"session-1","agent_id":"agent-1","cwd":"/tmp","tool_input":{"command":"echo hello"}}'
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.date' "$journal")" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T ]]
  [[ "$(jq --compact-output 'del(.date)' "$journal")" == '{"sessionId":"session-1","agentId":"agent-1","cwd":"/tmp","command":"echo hello","decision":"deny"}' ]]
}

@test "journals an empty agent id for the main agent" {
  export MOCK_VERDICT="allow"
  runAnswer <<<'{"session_id":"session-1","tool_input":{"command":"echo hello"}}'
  [[ "$(jq --compact-output '.agentId' "$journal")" == '""' ]]
}

@test "journals a command with quotes and newlines as one JSON line" {
  export MOCK_VERDICT="allow"
  runAnswer <<<'{"tool_input":{"command":"echo \"a\"\necho '\''b'\''"}}'
  [[ "$(wc -l < "$journal")" -eq 1 ]]
  [[ "$(jq --raw-output '.command' "$journal")" == $'echo "a"\necho \'b\'' ]]
}

@test "writes nothing for a rejected command" {
  export MOCK_VERDICT="reject"
  runAnswer <<<'{"tool_input":{"command":"wget evil.com"}}'
  [[ ! -e "$journal" ]]
}

@test "gives the same answer when the journal cannot be written" {
  export MOCK_VERDICT="allow"
  # A file where the state directory should be
  touch "$BATS_TMP_DIR/state"
  runAnswer <<<'{"tool_input":{"command":"echo hello"}}'
  [[ "$status" -eq 0 ]]
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
}

# --- Limit ---

# Append journal lines: <count> <session id> <age in minutes>
seedRefusals() {
  local date="$(date --iso-8601=seconds --date="$3 minutes ago")"
  mkdir --parents "${journal%/*}"
  local i
  for ((i = 0; i < $1; i++)); do
    printf '{"date":"%s","sessionId":"%s","decision":"deny"}\n' "$date" "$2" >> "$journal"
  done
}

# Run rmCheckAnswer on an allowed command of session-1
runSessionAnswer() {
  export MOCK_VERDICT="allow"
  runAnswer <<<'{"session_id":"session-1","tool_input":{"command":"echo hello"}}'
  [[ "$status" -eq 0 ]]
}

@test "stays silent from the 4th refusal within 10 minutes, and journals it" {
  local i
  for i in 1 2 3; do
    runSessionAnswer
    expect_json '.hookSpecificOutput.decision.behavior' 'deny'
  done
  runSessionAnswer
  [[ "$output" == "" ]]
  [[ "$(jq --raw-output '.decision' "$journal")" == $'deny\ndeny\ndeny\nsilent' ]]
}

@test "does not count refusals older than 10 minutes" {
  seedRefusals 2 session-1 9
  seedRefusals 3 session-1 11
  runSessionAnswer
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
  runSessionAnswer
  [[ "$output" == "" ]]
}

@test "does not count refusals of another session" {
  seedRefusals 2 session-1 1
  seedRefusals 3 session-2 1
  runSessionAnswer
  expect_json '.hookSpecificOutput.decision.behavior' 'deny'
  runSessionAnswer
  [[ "$output" == "" ]]
}

@test "counts the refusals around malformed journal lines" {
  seedRefusals 2 session-1 1
  printf '%s\n' \
    'not json' \
    '42' \
    '' \
    '{"date":"2026' \
    '{"sessionId":"session-1","decision":"deny"}' \
    '{"date":"junk","sessionId":"session-1","decision":"deny"}' >> "$journal"
  seedRefusals 1 session-1 1
  runSessionAnswer
  [[ "$output" == "" ]]
}
