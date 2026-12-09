bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/subagent.zsh"
  EN_SPACE=$' '

  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  export SESSION_DIR="$BATS_TMP_DIR/cache/claude/sessions/abc-123"
  mkdir -p "$SESSION_DIR/statusline"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[text]=15
    COLORS[claude-spinoff-subagent-running]=2
    COLORS[claude-spinoff-subagent-pending]=3
    COLORS[claude-spinoff-subagent-review-code]=11
    COLORS[claude-spinoff-subagent-review-spec]=12
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-subagent]=$'DOT '
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Run the segment for session abc-123 and print REPLY
run_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getSubagentSegment abc-123; print -rn -- \$REPLY"
}

@test "colors a running code review sub-agent with the claude-spinoff-subagent-review-code color" {
  echo '{"subagents":[{"id":"a1","status":"running","description":"Code review"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;11m'* ]]
}

@test "colors a running spec review sub-agent with the claude-spinoff-subagent-review-spec color" {
  echo '{"subagents":[{"id":"a1","status":"running","description":"Spec review"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;12m'* ]]
}

@test "matches review descriptions by their case-insensitive start" {
  echo '{"subagents":[{"id":"a1","status":"running","description":"code Review axis"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;11m'* ]]
}

@test "colors a pending review sub-agent with the claude-spinoff-subagent-pending color" {
  echo '{"subagents":[{"id":"a1","status":"pending","description":"Code review"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[38;5;3m'* ]]
}

@test "colors a running sub-agent with another description with the claude-spinoff-subagent-running color" {
  echo '{"subagents":[{"id":"a1","status":"running","description":"Explore the codebase"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;2m'* ]]
}

@test "keeps a U+2002 after each dot" {
  echo '{"subagents":[{"id":"b1","status":"pending"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[38;5;3mDOT \e[0m' ]]
}

@test "renders mixed pending and running dots in state file order" {
  echo '{"subagents":[{"id":"a1","status":"running"},{"id":"b1","status":"pending"},{"id":"a2","status":"running"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;2mDOT \e[0m\e[0m\e[38;5;3mDOT \e[0m\e[5m\e[38;5;2mDOT \e[0m\e[0m' ]]
}

@test "renders one dot per sub-agent" {
  echo '{"subagents":[{"id":"a1","status":"running"},{"id":"a2","status":"running"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "DOT${EN_SPACE}DOT${EN_SPACE}" ]]
}

@test "renders nothing when statusline/state.json is missing" {
  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing when statusline/state.json is not valid JSON" {
  echo '{"subagents":[' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing when the subagents list is empty" {
  echo '{"subagents":[]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
