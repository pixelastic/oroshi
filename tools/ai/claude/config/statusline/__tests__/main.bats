bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export OROSHI_SANDBOX=1
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"

  NBSP=$'\u00a0'
  EN_SPACE=$'\u2002'
  MARKER=$'\u2042'

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-spinoff-subagent-running]=2
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-cache-warm]=8
    COLORS[claude-cache-low]=15
    COLORS[claude-cache-medium]=3
    COLORS[claude-cache-high]=1
    COLORS[claude-threshold-low]=7
    COLORS[claude-threshold-medium]=3
    COLORS[claude-model]=146
    COLORS[claude-nextCost]=60
    COLORS[claude-mcp]=6
    COLORS[claude-ralph-auto]=226
    COLORS[claude-sudo-background]=29
  }
  context-badge() { echo "BADGE"; }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-ralph-auto]="AUTO"
    ICONS[claude-threshold-cache]="CACHE"
    ICONS[claude-threshold-cost]="COST"
    ICONS[claude-threshold-messages]="MSG"$'\u2002'
    ICONS[claude-threshold-tokens]="TOK"$'\u2002'
    ICONS[claude-mcp-algolia-docsearch]="MCP"
    ICONS[claude-spinoff-subagent]=$'DOT '
  }
  plan-directory() { echo ""; }
  plan-badge() { echo ""; }
  ralph-mode() { echo ""; }
  claude-cost() { :; }
  bats_mock colors-load-definitions context-badge icons-load-definitions plan-directory plan-badge ralph-mode claude-cost
}

statusline_json() {
  local dir="${1:-/some/dir}"
  local tokens="${2:-0}"
  local cost="${3:-0}"
  local session="${4:-test-session}"
  local transcript="${5:-}"
  local cacheWarm="${6:-}"
  local transcriptField=""
  [[ "$transcript" != "" ]] && transcriptField="\"transcript_path\": \"$transcript\","
  local cacheField=""
  [[ "$cacheWarm" != "" ]] && cacheField="\"prompt_cache\": { \"warm\": $cacheWarm },"
  cat <<EOF
{
  $transcriptField
  $cacheField
  "workspace": { "current_dir": "$dir" },
  "model": { "display_name": "test", "id": "${MODEL_ID:-}" },
  "cost": { "total_cost_usd": $cost },
  "context_window": {
    "current_usage": {
      "input_tokens": $tokens,
      "output_tokens": 0,
      "cache_creation_input_tokens": 0,
      "cache_read_input_tokens": 0
    },
    "used_percentage": 0
  },
  "session_id": "$session"
}
EOF
}

statusline_run() {
  statusline_json "$@" >"${BATS_TMP_DIR}/input.json"
  bats_run_zsh "${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh < '${BATS_TMP_DIR}/input.json'"
}

# Print the output without colors, with the right alignment padding squeezed to one no-break space
# The sub-agent marker, replaced by the subagent-status mod, is left out with its separator
plain_output() {
  bats_strip_ansi "$output" | sed "s/${NBSP}${MARKER}//; s/${NBSP}${NBSP}*/${NBSP}/g"
}

# Write a transcript that connects algolia-docsearch (icon "MCP") at $BATS_TMP_DIR/transcript.jsonl
# Usage: write_mcp_transcript
write_mcp_transcript() {
  jo type=attachment attachment="$(jo type=deferred_tools_delta addedNames="$(jo -a mcp__algolia-docsearch__query-docs)" removedNames="$(jo -a)")" >"$BATS_TMP_DIR/transcript.jsonl"
}

# Write a transcript at $BATS_TMP_DIR/transcript.jsonl: calls before a compaction, then calls after it
# Every call is stored as two assistant entries sharing a request identifier
# Usage: write_compacted_transcript <callsBefore> <callsAfter>
write_compacted_transcript() {
  local callsBefore="$1"
  local callsAfter="$2"
  local transcript="$BATS_TMP_DIR/transcript.jsonl"
  : >"$transcript"
  for n in $(seq 1 "$callsBefore"); do
    jo type=assistant requestId="before-$n" >>"$transcript"
  done
  jo type=system subtype=compact_boundary >>"$transcript"
  for n in $(seq 1 "$callsAfter"); do
    jo type=assistant requestId="after-$n" >>"$transcript"
    jo type=assistant requestId="after-$n" >>"$transcript"
  done
}

@test "renders badge, tokens, cost, and model" {
  statusline_run "/some/dir" 51000 0.05 "abc-123"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0.05${NBSP}CACHE${NBSP}test" ]]
}

@test "separator: joins non-empty segments with a no-break space" {
  write_mcp_transcript
  statusline_run "/some/dir" 51000 0.05 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0.05${NBSP}CACHE${NBSP}MCP${NBSP}test" ]]
}

@test "separator: leaves no trailing separator" {
  statusline_run "/some/dir" 51000 0.05 "x"
  [[ "$(plain_output)" != *"${NBSP}" ]]
  [[ "$(plain_output)" != *" " ]]
}

@test "separator: leaves no gap when a segment is empty" {
  context-badge() { echo ""; }
  bats_mock context-badge
  statusline_run "/some/dir" 51000 0.05 "x"
  [[ "$(plain_output)" == "MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0.05${NBSP}CACHE${NBSP}test" ]]
}

@test "messages: rendered from the transcript path" {
  jo type=assistant requestId=req-1 >"$BATS_TMP_DIR/transcript.jsonl"
  jo type=assistant requestId=req-2 >>"$BATS_TMP_DIR/transcript.jsonl"
  statusline_run "/some/dir" 51000 0.05 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}2${NBSP}TOK${EN_SPACE}51k${NBSP}COST0.05${NBSP}CACHE${NBSP}test" ]]
}

@test "mcp badge: rendered from the transcript path" {
  write_mcp_transcript
  statusline_run "/some/dir" 0 0 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == *"MCP${NBSP}test"* ]]
}

@test "mcp badge: no section when transcript_path is missing" {
  write_mcp_transcript
  statusline_run "/some/dir" 0 0 "x"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" != *"MCP"* ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}0k${NBSP}COST0${NBSP}CACHE${NBSP}test" ]]
}

@test "mcp badge: never reads ~/.claude.json" {
  write_mcp_transcript
  jq() {
    [[ "${*[-1]}" == *".claude.json" ]] && echo "$*" >>"$BATS_TMP_DIR/claude-json-reads"
    command jq "$@"
  }
  bats_mock jq
  statusline_run "/some/dir" 0 0 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/claude-json-reads" ]]
}

@test "mcp badge: --dry-run renders without a transcript" {
  bats_run_zsh "${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0${NBSP}(+0.01)${NBSP}CACHE${NBSP}Sonnet 4.6" ]]
}

@test "cache: indicator in the normal color when the input says the cache is warm" {
  statusline_run "/some/dir" 51000 0.05 "x" "" true
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0.05${NBSP}CACHE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;8m'"CACHE"* ]]
}

@test "cache: indicator in the white color when the input says the cache is cold and tokens are low" {
  statusline_run "/some/dir" 51000 0.05 "x" "" false
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0.05${NBSP}CACHE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;15m'"CACHE"* ]]
}

@test "cache: indicator in the yellow color when the input says the cache is cold and tokens are medium" {
  statusline_run "/some/dir" 80000 0.05 "x" "" false
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;3m'"CACHE"* ]]
}

@test "cache: indicator in the red color when the input says the cache is cold and tokens are high" {
  statusline_run "/some/dir" 120000 0.05 "x" "" false
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;1m'"CACHE"* ]]
}

@test "cache: indicator in the normal color when the input has no prompt_cache field" {
  statusline_run "/some/dir" 51000 0.05 "x"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;8m'"CACHE"* ]]
}

@test "end to end: tokens, messages and cache in the alert color on a cold cache" {
  write_compacted_transcript 30 120
  statusline_run "/some/dir" 200000 0 "x" "$BATS_TMP_DIR/transcript.jsonl" false
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}120${NBSP}TOK${EN_SPACE}200k${NBSP}COST0${NBSP}CACHE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;1m'"TOK${EN_SPACE}200k"* ]]
  [[ "$output" == *$'\e[38;5;1m'"MSG${EN_SPACE}120"* ]]
  [[ "$output" == *$'\e[38;5;1m'"CACHE"* ]]
}

@test "end to end: tokens, messages and cache in the normal color on a warm cache" {
  write_compacted_transcript 300 40
  statusline_run "/some/dir" 51000 0 "x" "$BATS_TMP_DIR/transcript.jsonl" true
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}40${NBSP}TOK${EN_SPACE}51k${NBSP}COST0${NBSP}CACHE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;8m'"TOK${EN_SPACE}51k"* ]]
  [[ "$output" == *$'\e[38;5;8m'"MSG${EN_SPACE}40"* ]]
  [[ "$output" == *$'\e[38;5;8m'"CACHE"* ]]
}

@test "end to end: normal cache, alert tokens and messages when the cache field is missing" {
  write_compacted_transcript 30 120
  statusline_run "/some/dir" 200000 0 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}120${NBSP}TOK${EN_SPACE}200k${NBSP}COST0${NBSP}CACHE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;1m'"TOK${EN_SPACE}200k"* ]]
  [[ "$output" == *$'\e[38;5;1m'"MSG${EN_SPACE}120"* ]]
}

@test "plan progress: badge included when plan active" {
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  bats_mock plan-directory plan-badge
  statusline_run "/some/dir"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == *"PLAN_BADGE"* ]]
}

@test "plan progress: segment absent when no plan" {
  statusline_run "/some/dir"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" != *"PLAN_BADGE"* ]]
}

@test "sub-agent marker: sits between the tangent and background segments" {
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  mkdir -p "$BATS_TMP_DIR/state/tangent/abc-123/naming"
  echo "open" >"$BATS_TMP_DIR/state/tangent/abc-123/naming/status.txt"
  mkdir -p "$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline"
  echo '{"shells":[{"id":"b1","status":"running"}]}' >"$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline/state.json"
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-spinoff-tangent-icon]=226
    COLORS[claude-spinoff-background]=6
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-tangent]="TAN"
    ICONS[claude-spinoff-background]="BG"
  }
  bats_mock colors-load-definitions icons-load-definitions

  statusline_run "/some/dir" 0 0 "abc-123"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == *"TAN${NBSP}${MARKER}${NBSP}BG${NBSP}"* ]]
}

@test "mcp badge: rendered after the plan badge" {
  write_mcp_transcript
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  bats_mock plan-directory plan-badge
  statusline_run "/some/dir" 0 0 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$(plain_output)" == *"PLAN_BADGE${NBSP}MCP"* ]]
}

@test "ralph auto: yellow icon right after the plan badge when mode is auto" {
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  ralph-mode() { [[ "$1" == "/some/plan/dir" ]] && echo "auto"; }
  bats_mock plan-directory plan-badge ralph-mode
  statusline_run "/some/dir"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == *"PLAN_BADGE${NBSP}AUTO${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;226m'"AUTO"* ]]
}

@test "ralph auto: no icon when mode is single" {
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  ralph-mode() { echo "single"; }
  bats_mock plan-directory plan-badge ralph-mode
  statusline_run "/some/dir"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" != *"AUTO"* ]]
}

@test "ralph auto: no icon when ralph.json does not exist" {
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  bats_mock plan-directory plan-badge
  statusline_run "/some/dir"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" != *"AUTO"* ]]
}

@test "tangent: yellow icon for an open tangent of the session, before the sub-agent marker" {
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  mkdir -p "$BATS_TMP_DIR/state/tangent/my-session/naming"
  echo "open" >"$BATS_TMP_DIR/state/tangent/my-session/naming/status.txt"
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-spinoff-tangent-icon]=226
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-tangent]="TAN"
  }
  bats_mock plan-directory plan-badge colors-load-definitions icons-load-definitions

  statusline_run "/some/dir" 0 0 "my-session"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == *"TAN${NBSP}PLAN_BADGE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;226m'"TAN"* ]]
}

@test "worker: green icon for an open worker of the session, before the tangent icons" {
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  mkdir -p "$BATS_TMP_DIR/state/worker/my-session/naming"
  echo "open" >"$BATS_TMP_DIR/state/worker/my-session/naming/status.txt"
  mkdir -p "$BATS_TMP_DIR/state/tangent/my-session/naming"
  echo "open" >"$BATS_TMP_DIR/state/tangent/my-session/naming/status.txt"
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN_BADGE"; }
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-spinoff-tangent-icon]=226
    COLORS[claude-spinoff-worker-icon]=46
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-tangent]="TAN"
    ICONS[claude-spinoff-worker]="WRK"
  }
  bats_mock plan-directory plan-badge colors-load-definitions icons-load-definitions

  statusline_run "/some/dir" 0 0 "my-session"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == *"WRK${NBSP}TAN${NBSP}PLAN_BADGE${NBSP}test" ]]
  [[ "$output" == *$'\e[38;5;46m'"WRK"* ]]
}

@test "right alignment: pads the right part up to the fixed full-screen width" {
  write_mcp_transcript
  statusline_run "/some/dir" 51000 0.05 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  local plain="$(bats_strip_ansi "$output")"
  [[ "${#plain}" -eq 152 ]]
  [[ "$plain" =~ ^BADGE.*COST0\.05${NBSP}CACHE${NBSP}${MARKER}(${NBSP}){2,}MCP${NBSP}test$ ]]
}

@test "right alignment: pads to the real screen width before the first message" {
  statusline_run "/some/dir" 51000 0.05 "x"
  [[ "$status" -eq 0 ]]
  local plain="$(bats_strip_ansi "$output")"
  [[ "${#plain}" -eq 147 ]]
}

@test "right alignment: ignores COLUMNS" {
  write_mcp_transcript
  bats_mock_env COLUMNS 30
  statusline_run "/some/dir" 51000 0.05 "x" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  local plain="$(bats_strip_ansi "$output")"
  [[ "${#plain}" -eq 152 ]]
}

@test "context: tangent session passes its slug to the badge" {
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  mkdir -p "$BATS_TMP_DIR/state/tangent/main-1/some-slug"
  touch "$BATS_TMP_DIR/state/tangent/main-1/some-slug/session-tangent-1"
  context-badge() { [[ "$2" == "--tangent" ]] && echo "BADGE[$3]" || echo "BADGE"; }
  bats_mock context-badge
  statusline_run "/some/dir" 0 0 "tangent-1"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE[some-slug]"* ]]
}

@test "context: normal session shows the plain badge" {
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  context-badge() { [[ "$2" == "--tangent" ]] && echo "BADGE[$3]" || echo "BADGE"; }
  bats_mock context-badge
  statusline_run "/some/dir" 0 0 "normal-1"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == "BADGE${NBSP}"* ]]
}

@test "next cost: rendered after the cost, priced from the model id and the cache flag" {
  MODEL_ID="claude-sonnet-5-5" statusline_run "/some/dir" 84000 0.05 "x" "" true
  [[ "$(plain_output)" == "BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}84k${NBSP}COST0.05${NBSP}(+0.017)${NBSP}CACHE${NBSP}test" ]]

  MODEL_ID="claude-sonnet-5-5" statusline_run "/some/dir" 84000 0.05 "x" "" false
  [[ "$(plain_output)" == *"COST0.05${NBSP}(+0.21)${NBSP}CACHE"* ]]
}

@test "next cost: not rendered for an unknown model" {
  MODEL_ID="claude-unknown-9" statusline_run "/some/dir" 84000 0.05 "x" "" true
  [[ "$(plain_output)" != *"(+"* ]]
}

@test "next cost: --dry-run renders it with a fake model" {
  bats_run_zsh "${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"
  [[ "$(plain_output)" == *"(+0.01)"* ]]
}

@test "month cost: rendered on the right, before the mcp badge" {
  write_mcp_transcript
  mkdir -p "$CLAUDE_COST_DIR"
  echo '{"total":142.4}' >"$CLAUDE_COST_DIR/$(date --utc +%Y-%m).json"
  statusline_run "/some/dir" 0 0 "abc-123" "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$(plain_output)" == *"142 / 0${NBSP}MCP${NBSP}test" ]]
}

@test "sudo: the whole line sits on the sudo background" {
  bats_run_zsh "unset OROSHI_SANDBOX; ${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"

  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[48;5;29m'* ]]
  # Each reset is followed by the background again
  [[ "$output" == *$'\e[0m\e[48;5;29m'* ]]
}

@test "sudo: no background outside sudo mode" {
  bats_run_zsh "export OROSHI_SANDBOX=1; ${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"

  [[ "$status" -eq 0 ]]
  [[ "$output" != *"48;5;29m"* ]]
}
