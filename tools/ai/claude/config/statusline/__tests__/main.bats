bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export OROSHI_SANDBOX=1
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"

  NBSP=$'\u00a0'
  MARKER=$'\u2042'

  # Stub every external helper of main.zsh, so the output only depends on the inputs
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-cache-high]=1
    COLORS[claude-sudo-background]=29
    COLORS[claude-ralph-auto]=226
    COLORS[claude-mcp]=6
    COLORS[claude-spinoff-worker-icon]=46
    COLORS[claude-spinoff-tangent-icon]=226
    COLORS[claude-spinoff-background]=6
    COLORS[claude-spinoff-monitor]=6
  }
  context-badge() { echo "BADGE"; }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-ralph-auto]="AUTO"
    ICONS[claude-threshold-cache]="CACHE"
    ICONS[claude-threshold-cost]="COST"
    ICONS[claude-threshold-messages]="MSG"
    ICONS[claude-threshold-tokens]="TOK"
    ICONS[claude-mcp-algolia-docsearch]="MCP"
    ICONS[claude-spinoff-worker]="WRK"
    ICONS[claude-spinoff-tangent]="TAN"
    ICONS[claude-spinoff-background]="BG"
    ICONS[claude-spinoff-monitor]="MON"
  }
  plan-directory() { echo ""; }
  plan-badge() { echo ""; }
  ralph-mode() { echo ""; }
  # The detached cost synchronization would write into BATS_TMP_DIR during cleanup
  claude-cost() { :; }
  bats_mock claude-cost colors-load-definitions context-badge icons-load-definitions plan-directory plan-badge ralph-mode
}

# Render the statusline from a Claude Code JSON
# Usage: statusline_run <tokens> [cacheWarm] [transcriptPath]
statusline_run() {
  jq --null-input \
    --argjson tokens "$1" \
    --argjson warm "${2:-null}" \
    --arg transcript "${3:-}" \
    '{
      transcript_path: $transcript,
      prompt_cache: { warm: $warm },
      workspace: { current_dir: "/some/dir" },
      model: { display_name: "test", id: "claude-sonnet-5-5" },
      cost: { total_cost_usd: 0.05 },
      context_window: { current_usage: {
        input_tokens: $tokens, output_tokens: 0,
        cache_creation_input_tokens: 0, cache_read_input_tokens: 0
      } },
      session_id: "abc-123"
    }' >"${BATS_TMP_DIR}/input.json"
  bats_run_zsh "${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh < '${BATS_TMP_DIR}/input.json'"
}

# Write a transcript with one model call and the algolia-docsearch server (icon "MCP")
# Usage: write_transcript
write_transcript() {
  jo type=assistant requestId=req-1 >"$BATS_TMP_DIR/transcript.jsonl"
  jo type=attachment attachment="$(jo type=deferred_tools_delta addedNames="$(jo -a mcp__algolia-docsearch__query-docs)" removedNames="$(jo -a)")" >>"$BATS_TMP_DIR/transcript.jsonl"
}

@test "joins every segment in order, the left part and the right part apart" {
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"

  # One open worker and one open tangent
  mkdir -p "$BATS_TMP_DIR/state/worker/abc-123/naming" "$BATS_TMP_DIR/state/tangent/abc-123/naming"
  echo "open" >"$BATS_TMP_DIR/state/worker/abc-123/naming/status.txt"
  echo "open" >"$BATS_TMP_DIR/state/tangent/abc-123/naming/status.txt"

  # One running background shell and one running monitor
  local sessionDirectory="$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline"
  mkdir -p "$sessionDirectory"
  echo '{"shells":[{"status":"running"}],"monitors":[{"status":"running"}]}' >"$sessionDirectory/state.json"

  # An active plan in auto mode
  plan-directory() { echo "/some/plan/dir"; }
  plan-badge() { echo "PLAN"; }
  ralph-mode() { echo "auto"; }
  bats_mock plan-directory plan-badge ralph-mode

  # A month cost, then a transcript with one message and one MCP server
  mkdir -p "$CLAUDE_COST_DIR"
  echo '{"total":142.4}' >"$CLAUDE_COST_DIR/$(date --utc +%Y-%m).json"
  write_transcript

  statusline_run 120000 false "$BATS_TMP_DIR/transcript.jsonl"
  [[ "$status" -eq 0 ]]

  local left="BADGE MSG1 TOK120k COST0.05 (+0.3) CACHE WRK TAN ${MARKER} BG MON PLAN AUTO"
  # The month cost holds plain spaces, only the separators are no-break spaces
  local right="142 / 0${NBSP}MCP${NBSP}test"
  local plain="$(bats_strip_ansi "$output")"
  # The padding between the two parts fills the full-screen width
  [[ "${#plain}" -eq 152 ]]
  [[ "$plain" =~ ^"${left// /$NBSP}"(${NBSP}){2,}"$right"$ ]]
  # The cold cache flag of the input reaches the segments
  [[ "$output" == *$'\e[38;5;1m'"CACHE"* ]]
}

@test "leaves no separator for an empty segment" {
  context-badge() { echo ""; }
  bats_mock context-badge

  statusline_run 51000
  local plain="$(bats_strip_ansi "$output")"
  [[ "$plain" == "MSG0${NBSP}TOK51k${NBSP}"* ]]
  [[ "$plain" != *"${NBSP}" ]]
}

@test "pads to the real screen width before the first message" {
  statusline_run 51000
  local plain="$(bats_strip_ansi "$output")"
  [[ "${#plain}" -eq 147 ]]
}

@test "ignores COLUMNS" {
  write_transcript
  bats_mock_env COLUMNS 30

  statusline_run 51000 "" "$BATS_TMP_DIR/transcript.jsonl"
  local plain="$(bats_strip_ansi "$output")"
  [[ "${#plain}" -eq 152 ]]
}

@test "renders fake session data with --dry-run" {
  bats_run_zsh "${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == *"TOK51k"*"Sonnet 4.6" ]]
}

@test "puts the whole line on the sudo background outside the sandbox" {
  bats_run_zsh "unset OROSHI_SANDBOX; ${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"

  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[48;5;29m'* ]]
  # Each reset is followed by the background again
  [[ "$output" == *$'\e[0m\e[48;5;29m'* ]]
}

@test "sets no background inside the sandbox" {
  bats_run_zsh "export OROSHI_SANDBOX=1; ${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh --dry-run"

  [[ "$status" -eq 0 ]]
  [[ "$output" != *"48;5;29m"* ]]
}

@test "cuts the MCP list to keep the rest of the right part" {
  write_transcript
  local names=()
  local index
  for index in {1..20}; do
    names+=("mcp__long_server_name_${index}__tool")
  done
  jo type=attachment attachment="$(jo type=deferred_tools_delta addedNames="$(jo -a "${names[@]}")" removedNames="$(jo -a)")" >>"$BATS_TMP_DIR/transcript.jsonl"

  statusline_run 1000 true "$BATS_TMP_DIR/transcript.jsonl"
  local plain="$(bats_strip_ansi "$output")"
  [[ "$plain" == *"long_server_name_1 "*"…${NBSP}test" ]]
  [[ "$plain" != *"long_server_name_20"* ]]
}
