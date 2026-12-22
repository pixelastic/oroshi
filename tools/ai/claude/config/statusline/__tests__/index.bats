bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"

  NBSP=$'\u00a0'
  EN_SPACE=$'\u2002'

  INDEX="${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh"

  # Stub every external helper of main.zsh so the output only depends on the JSON input
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-cache-warm]=8
    COLORS[claude-cache-low]=15
    COLORS[claude-cache-medium]=3
    COLORS[claude-cache-high]=1
    COLORS[claude-threshold-low]=7
    COLORS[claude-threshold-medium]=3
    COLORS[claude-model]=146
    COLORS[claude-mcp]=6
    COLORS[claude-ralph-auto]=226
  }
  context-badge() { echo "BADGE"; }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-ralph-auto]="AUTO"
    ICONS[claude-threshold-cache]="CACHE"
    ICONS[claude-threshold-cost]="COST"
    ICONS[claude-threshold-messages]="MSG"$'\u2002'
    ICONS[claude-threshold-tokens]="TOK"$'\u2002'
  }
  # The detached cost synchronization would write into BATS_TMP_DIR during cleanup
  claude-cost() { :; }
  plan-directory() { echo ""; }
  plan-badge() { echo ""; }
  ralph-mode() { echo ""; }
  bats_mock claude-cost colors-load-definitions context-badge icons-load-definitions plan-directory plan-badge ralph-mode
}

@test "renders the statusline from the Claude Code JSON" {
  cat >"${BATS_TMP_DIR}/input.json" <<EOF
{
  "workspace": { "current_dir": "/some/dir" },
  "model": { "display_name": "test" },
  "cost": { "total_cost_usd": 0.05 },
  "context_window": {
    "current_usage": {
      "input_tokens": 51000,
      "output_tokens": 0,
      "cache_creation_input_tokens": 0,
      "cache_read_input_tokens": 0
    },
    "used_percentage": 0
  },
  "session_id": "abc-123"
}
EOF
  bats_run_zsh "${INDEX} < '${BATS_TMP_DIR}/input.json'"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" =~ ^BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0\.05${NBSP}CACHE${NBSP}(${NBSP})+test$ ]]
}

@test "sources the main.zsh of the current OROSHI_ROOT" {
  local fakeRoot="${BATS_TMP_DIR}/oroshi"
  local fakeDir="${fakeRoot}/tools/ai/claude/config/statusline"
  mkdir -p "$fakeDir"
  echo 'print "fake main from $OROSHI_ROOT"' >"${fakeDir}/main.zsh"

  # zshenv resets OROSHI_ROOT in child shells, so override it after startup and source the entry point
  bats_run_zsh "OROSHI_ROOT='${fakeRoot}'; source '${INDEX}'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "fake main from ${fakeRoot}" ]]
}

@test "supports --dry-run" {
  bats_run_zsh "${INDEX} --dry-run"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" =~ ^BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0${NBSP}\(\+0\.01\)${NBSP}CACHE${NBSP}(${NBSP})+Sonnet\ 4\.6$ ]]
}

@test "colors the cache icon from the token count when the cache is cold" {
  cat >"${BATS_TMP_DIR}/input.json" <<JSON
{
  "prompt_cache": { "warm": false },
  "workspace": { "current_dir": "/some/dir" },
  "model": { "display_name": "test" },
  "cost": { "total_cost_usd": 0 },
  "context_window": {
    "current_usage": {
      "input_tokens": 80000,
      "output_tokens": 0,
      "cache_creation_input_tokens": 0,
      "cache_read_input_tokens": 0
    },
    "used_percentage": 0
  },
  "session_id": "abc-123"
}
JSON
  bats_run_zsh "${INDEX} < '${BATS_TMP_DIR}/input.json'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;3m'"CACHE"* ]]
}
